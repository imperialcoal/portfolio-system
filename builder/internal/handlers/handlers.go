// Package handlers serves HTML pages and HTMX fragments for the portfolio builder.
//
// Every handler either:
//
//	a) Renders a full page (dashboard pages, login) via ExecuteTemplate
//	b) Returns an HTML fragment consumed by hx-swap (mutations, partials)
//
// There is no JSON API surface. The contracts package still defines the Go structs
// used internally; they just never get marshalled to JSON for the browser.
package handlers

import (
	"fmt"
	"html/template"
	"log/slog"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/google/uuid"
	"github.com/imperialcoal/portfolio-system/builder/internal/config"
	"github.com/imperialcoal/portfolio-system/builder/internal/contracts"
	"github.com/imperialcoal/portfolio-system/builder/internal/github"
)

// Handler holds shared dependencies for all route handlers.
type Handler struct {
	cfg  *config.Config
	gh   *github.Client
	tmpl *template.Template
}

func New(cfg *config.Config, gh *github.Client, tmpl *template.Template) *Handler {
	return &Handler{cfg: cfg, gh: gh, tmpl: tmpl}
}

// TemplateFuncs returns the FuncMap registered on every template.
func TemplateFuncs() template.FuncMap {
	return template.FuncMap{
		"firstName": func(name string) string {
			parts := strings.Fields(name)
			if len(parts) == 0 {
				return name
			}
			return parts[0]
		},
		"formatTime": func(t time.Time) string {
			if t.IsZero() {
				return "—"
			}
			return t.Format("02 Jan 2006 15:04 UTC")
		},
		"formatDateInput": func(v interface{}) string {
			switch t := v.(type) {
			case time.Time:
				if t.IsZero() {
					return ""
				}
				return t.Format("2006-01-02")
			case *time.Time:
				if t == nil || t.IsZero() {
					return ""
				}
				return t.Format("2006-01-02")
			}
			return ""
		},
		"joinStrings": func(ss []string) string { return strings.Join(ss, ", ") },
		"joinLines":   func(ss []string) string { return strings.Join(ss, "\n") },
		"slice": func(s string, start, end int) string {
			if end > len(s) {
				end = len(s)
			}
			return s[start:end]
		},
		"not": func(b bool) bool { return !b },
	}
}

// ─── Page data types ──────────────────────────────────────────────────────────

type baseData struct {
	ActiveNav    string
	PageTitle    string
	PortfolioURL string
}

type overviewData struct {
	baseData
	Doc            contracts.PortfolioDocument
	NotInitialized bool
}

type profileData struct {
	baseData
	Doc       contracts.PortfolioDocument
	Platforms []string
}

type skillsData struct {
	baseData
	Doc contracts.PortfolioDocument
}

type projectsData struct {
	baseData
	Projects []contracts.ProjectRef
}

type projectEditData struct {
	baseData
	Project  contracts.Project
	IsNew    bool
	Statuses []string
}

// ─── Health ──────────────────────────────────────────────────────────────────

func (h *Handler) Health(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/plain")
	fmt.Fprintln(w, "ok")
}

// ─── Auth ─────────────────────────────────────────────────────────────────────

func (h *Handler) LoginPage(w http.ResponseWriter, r *http.Request) {
	if c, err := r.Cookie("admin_token"); err == nil && c.Value == h.cfg.AdminSecret {
		http.Redirect(w, r, "/dashboard", http.StatusFound)
		return
	}
	h.renderPage(w, "login.html", map[string]any{"Error": ""})
}

func (h *Handler) LoginSubmit(w http.ResponseWriter, r *http.Request) {
	if r.FormValue("secret") != h.cfg.AdminSecret {
		h.renderPage(w, "login.html", map[string]any{"Error": "Invalid secret."})
		return
	}
	http.SetCookie(w, &http.Cookie{
		Name:     "admin_token",
		Value:    h.cfg.AdminSecret,
		Path:     "/",
		HttpOnly: true,
		Secure:   h.cfg.Env == "production",
		SameSite: http.SameSiteStrictMode,
	})
	from := r.URL.Query().Get("from")
	if from == "" || from == "/login" {
		from = "/dashboard"
	}
	http.Redirect(w, r, from, http.StatusFound)
}

func (h *Handler) Logout(w http.ResponseWriter, r *http.Request) {
	http.SetCookie(w, &http.Cookie{
		Name: "admin_token", Value: "", Path: "/", MaxAge: -1, HttpOnly: true,
	})
	http.Redirect(w, r, "/login", http.StatusFound)
}

// ─── Dashboard pages ──────────────────────────────────────────────────────────

func (h *Handler) DashboardOverview(w http.ResponseWriter, r *http.Request) {
	content, _, err := h.gh.GetFile(r.Context(), "content/portfolio.json")
	if err != nil {
		h.renderError(w, "Failed to reach content repo", http.StatusInternalServerError)
		return
	}
	data := overviewData{
		baseData:       baseData{ActiveNav: "overview", PageTitle: "Overview", PortfolioURL: h.cfg.PortfolioURL},
		NotInitialized: content == nil,
	}
	if content != nil {
		if err := unmarshalJSON(content, &data.Doc); err != nil {
			h.renderError(w, "Failed to parse portfolio document", http.StatusInternalServerError)
			return
		}
	}
	h.renderPage(w, "dashboard_overview.html", data)
}

func (h *Handler) DashboardProfile(w http.ResponseWriter, r *http.Request) {
	doc, err := h.loadDoc(r)
	if err != nil {
		h.renderError(w, "Failed to load portfolio", http.StatusInternalServerError)
		return
	}
	h.renderPage(w, "dashboard_profile.html", profileData{
		baseData:  baseData{ActiveNav: "profile", PageTitle: "Profile", PortfolioURL: h.cfg.PortfolioURL},
		Doc:       *doc,
		Platforms: []string{"github", "linkedin", "twitter", "bluesky", "website", "email"},
	})
}

func (h *Handler) DashboardSkills(w http.ResponseWriter, r *http.Request) {
	doc, err := h.loadDoc(r)
	if err != nil {
		h.renderError(w, "Failed to load portfolio", http.StatusInternalServerError)
		return
	}
	h.renderPage(w, "dashboard_skills.html", skillsData{
		baseData: baseData{ActiveNav: "skills", PageTitle: "Skills", PortfolioURL: h.cfg.PortfolioURL},
		Doc:      *doc,
	})
}

func (h *Handler) DashboardExperience(w http.ResponseWriter, r *http.Request) {
	doc, err := h.loadDoc(r)
	if err != nil {
		h.renderError(w, "Failed to load portfolio", http.StatusInternalServerError)
		return
	}
	h.renderPage(w, "dashboard_experience.html", skillsData{
		baseData: baseData{ActiveNav: "experience", PageTitle: "Experience", PortfolioURL: h.cfg.PortfolioURL},
		Doc:      *doc,
	})
}

func (h *Handler) DashboardProjects(w http.ResponseWriter, r *http.Request) {
	doc, err := h.loadDoc(r)
	if err != nil {
		h.renderError(w, "Failed to load portfolio", http.StatusInternalServerError)
		return
	}
	h.renderPage(w, "dashboard_projects.html", projectsData{
		baseData: baseData{ActiveNav: "projects", PageTitle: "Projects", PortfolioURL: h.cfg.PortfolioURL},
		Projects: doc.ProjectRefs,
	})
}

func (h *Handler) DashboardProjectNew(w http.ResponseWriter, r *http.Request) {
	h.renderPage(w, "dashboard_project_edit.html", projectEditData{
		baseData: baseData{ActiveNav: "projects", PageTitle: "New project", PortfolioURL: h.cfg.PortfolioURL},
		IsNew:    true,
		Statuses: []string{"active", "in-progress", "archived", "on-hold"},
	})
}

func (h *Handler) DashboardProjectEdit(w http.ResponseWriter, r *http.Request) {
	slug := chi.URLParam(r, "slug")
	content, _, err := h.gh.GetFile(r.Context(), fmt.Sprintf("content/projects/%s.json", slug))
	if err != nil || content == nil {
		h.renderError(w, "Project not found", http.StatusNotFound)
		return
	}
	var project contracts.Project
	if err := unmarshalJSON(content, &project); err != nil {
		h.renderError(w, "Failed to parse project", http.StatusInternalServerError)
		return
	}
	h.renderPage(w, "dashboard_project_edit.html", projectEditData{
		baseData: baseData{ActiveNav: "projects", PageTitle: project.Title, PortfolioURL: h.cfg.PortfolioURL},
		Project:  project,
		IsNew:    false,
		Statuses: []string{"active", "in-progress", "archived", "on-hold"},
	})
}

func (h *Handler) DashboardEducation(w http.ResponseWriter, r *http.Request) {
	doc, err := h.loadDoc(r)
	if err != nil {
		h.renderError(w, "Failed to load portfolio", http.StatusInternalServerError)
		return
	}
	h.renderPage(w, "dashboard_education.html", skillsData{
		baseData: baseData{ActiveNav: "education", PageTitle: "Education", PortfolioURL: h.cfg.PortfolioURL},
		Doc:      *doc,
	})
}

// ─── HTMX mutation endpoints ──────────────────────────────────────────────────

func (h *Handler) InitializeContentRepo(w http.ResponseWriter, r *http.Request) {
	existing, _, _ := h.gh.GetFile(r.Context(), "content/portfolio.json")
	if existing != nil {
		h.renderFragment(w, "inline_error", map[string]any{"Message": "Content repo already initialized."})
		return
	}
	doc := emptyDoc()
	content, _ := marshalIndentJSON(doc)
	if _, err := h.gh.UpsertFile(r.Context(), "content/portfolio.json",
		"chore: initialize portfolio content", content, ""); err != nil {
		slog.Error("InitializeContentRepo", "error", err)
		h.renderFragment(w, "inline_error", map[string]any{"Message": "Failed to initialize. Check server logs."})
		return
	}
	h.gh.UpsertFile(r.Context(), "content/projects/.gitkeep", "chore: create projects dir", []byte(""), "")
	w.Header().Set("HX-Redirect", "/dashboard")
	w.WriteHeader(http.StatusOK)
}

func (h *Handler) UpdateProfile(w http.ResponseWriter, r *http.Request) {
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil {
		h.renderFragment(w, "inline_error", map[string]any{"Message": "Failed to load portfolio."})
		return
	}
	r.ParseForm()
	doc.Profile.Name = r.FormValue("name")
	doc.Profile.Title = r.FormValue("title")
	doc.Profile.Tagline = r.FormValue("tagline")
	doc.Profile.Bio = r.FormValue("bio")
	doc.Profile.Location = strPtr(r.FormValue("location"))
	doc.Profile.AvatarURL = strPtr(r.FormValue("avatarUrl"))
	doc.Profile.AvailableForWork = r.FormValue("availableForWork") == "true"
	doc.LastUpdatedAt = time.Now().UTC()

	content, _ := marshalIndentJSON(doc)
	if _, err := h.gh.UpsertFile(r.Context(), "content/portfolio.json",
		"feat: update profile", content, sha); err != nil {
		slog.Error("UpdateProfile", "error", err)
		h.renderFragment(w, "inline_error", map[string]any{"Message": "Failed to save. Try again."})
		return
	}
	h.renderFragment(w, "inline_success", map[string]any{"Message": "Profile saved."})
}

func (h *Handler) AddSocial(w http.ResponseWriter, r *http.Request) {
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil {
		return
	}
	doc.Profile.Socials = append(doc.Profile.Socials, contracts.SocialLink{Platform: "github"})
	doc.LastUpdatedAt = time.Now().UTC()
	content, _ := marshalIndentJSON(doc)
	h.gh.UpsertFile(r.Context(), "content/portfolio.json", "chore: add social link", content, sha)
	h.renderFragment(w, "socials_partial", map[string]any{
		"Socials":   doc.Profile.Socials,
		"Platforms": []string{"github", "linkedin", "twitter", "bluesky", "website", "email"},
	})
}

func (h *Handler) RemoveSocial(w http.ResponseWriter, r *http.Request) {
	idx, _ := strconv.Atoi(chi.URLParam(r, "index"))
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil || idx < 0 || idx >= len(doc.Profile.Socials) {
		return
	}
	doc.Profile.Socials = append(doc.Profile.Socials[:idx], doc.Profile.Socials[idx+1:]...)
	doc.LastUpdatedAt = time.Now().UTC()
	content, _ := marshalIndentJSON(doc)
	h.gh.UpsertFile(r.Context(), "content/portfolio.json", "chore: remove social link", content, sha)
	h.renderFragment(w, "socials_partial", map[string]any{
		"Socials":   doc.Profile.Socials,
		"Platforms": []string{"github", "linkedin", "twitter", "bluesky", "website", "email"},
	})
}

func (h *Handler) AddSkill(w http.ResponseWriter, r *http.Request) {
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil {
		return
	}
	doc.Skills = append(doc.Skills, contracts.Skill{
		ID: uuid.New().String(), Category: "General", Level: contracts.SkillLevelProficient,
	})
	doc.LastUpdatedAt = time.Now().UTC()
	content, _ := marshalIndentJSON(doc)
	h.gh.UpsertFile(r.Context(), "content/portfolio.json", "chore: add skill", content, sha)
	h.renderFragment(w, "skills_partial", map[string]any{"Doc": *doc})
}

func (h *Handler) UpdateSkill(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil {
		return
	}
	r.ParseForm()
	var updated contracts.Skill
	for i := range doc.Skills {
		if doc.Skills[i].ID == id {
			doc.Skills[i].Name = r.FormValue("name")
			doc.Skills[i].Category = r.FormValue("category")
			doc.Skills[i].Level = contracts.SkillLevel(r.FormValue("level"))
			updated = doc.Skills[i]
			break
		}
	}
	doc.LastUpdatedAt = time.Now().UTC()
	content, _ := marshalIndentJSON(doc)
	h.gh.UpsertFile(r.Context(), "content/portfolio.json",
		fmt.Sprintf("chore: update skill %s", id), content, sha)
	h.renderFragment(w, "skill_row", map[string]any{"Skill": updated})
}

func (h *Handler) DeleteSkill(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil {
		return
	}
	out := doc.Skills[:0]
	for _, s := range doc.Skills {
		if s.ID != id {
			out = append(out, s)
		}
	}
	doc.Skills = out
	doc.LastUpdatedAt = time.Now().UTC()
	content, _ := marshalIndentJSON(doc)
	h.gh.UpsertFile(r.Context(), "content/portfolio.json",
		fmt.Sprintf("chore: delete skill %s", id), content, sha)
	h.renderFragment(w, "skills_partial", map[string]any{"Doc": *doc})
}

func (h *Handler) CreateProject(w http.ResponseWriter, r *http.Request) {
	r.ParseForm()
	project := h.projectFromForm(r)
	project.ID = uuid.New().String()
	h.saveProject(w, r, project, true)
}

func (h *Handler) UpsertProject(w http.ResponseWriter, r *http.Request) {
	r.ParseForm()
	project := h.projectFromForm(r)
	project.Slug = chi.URLParam(r, "slug")
	h.saveProject(w, r, project, false)
}

func (h *Handler) DeleteProject(w http.ResponseWriter, r *http.Request) {
	slug := chi.URLParam(r, "slug")
	path := fmt.Sprintf("content/projects/%s.json", slug)
	_, sha, err := h.gh.GetFile(r.Context(), path)
	if err != nil || sha == "" {
		w.WriteHeader(http.StatusNotFound)
		return
	}
	if err := h.gh.DeleteFile(r.Context(), path,
		fmt.Sprintf("chore: delete project %s", slug), sha); err != nil {
		slog.Error("DeleteProject", "error", err, "slug", slug)
		w.WriteHeader(http.StatusInternalServerError)
		return
	}
	if doc, docSHA, err := h.loadDocWithSHA(r); err == nil {
		out := doc.ProjectRefs[:0]
		for _, pr := range doc.ProjectRefs {
			if pr.Slug != slug {
				out = append(out, pr)
			}
		}
		doc.ProjectRefs = out
		doc.LastUpdatedAt = time.Now().UTC()
		c, _ := marshalIndentJSON(doc)
		h.gh.UpsertFile(r.Context(), "content/portfolio.json",
			fmt.Sprintf("chore: remove projectRef %s", slug), c, docSHA)
	}
	w.Header().Set("HX-Redirect", "/dashboard/projects")
	w.WriteHeader(http.StatusOK)
}

// ─── Internal helpers ─────────────────────────────────────────────────────────

func (h *Handler) saveProject(w http.ResponseWriter, r *http.Request, project contracts.Project, isNew bool) {
	path := fmt.Sprintf("content/projects/%s.json", project.Slug)
	_, sha, _ := h.gh.GetFile(r.Context(), path)
	content, _ := marshalIndentJSON(project)
	verb := "chore"
	if isNew {
		verb = "feat"
	}
	if _, err := h.gh.UpsertFile(r.Context(), path,
		fmt.Sprintf("%s: upsert project %s", verb, project.Slug), content, sha); err != nil {
		slog.Error("saveProject", "error", err, "slug", project.Slug)
		h.renderFragment(w, "inline_error", map[string]any{"Message": "Failed to save project."})
		return
	}
	if doc, docSHA, err := h.loadDocWithSHA(r); err == nil {
		ref := contracts.ProjectRef{
			ID: project.ID, Slug: project.Slug, Title: project.Title,
			Featured: project.Featured, Order: project.Order,
		}
		found := false
		for i, pr := range doc.ProjectRefs {
			if pr.Slug == project.Slug {
				doc.ProjectRefs[i] = ref
				found = true
				break
			}
		}
		if !found {
			doc.ProjectRefs = append(doc.ProjectRefs, ref)
		}
		doc.LastUpdatedAt = time.Now().UTC()
		dc, _ := marshalIndentJSON(doc)
		h.gh.UpsertFile(r.Context(), "content/portfolio.json",
			fmt.Sprintf("chore: sync projectRef %s", project.Slug), dc, docSHA)
	}
	if isNew {
		w.Header().Set("HX-Redirect", fmt.Sprintf("/dashboard/projects/%s", project.Slug))
		w.WriteHeader(http.StatusOK)
		return
	}
	h.renderFragment(w, "inline_success", map[string]any{"Message": "Project saved."})
}

func (h *Handler) projectFromForm(r *http.Request) contracts.Project {
	order, _ := strconv.Atoi(r.FormValue("order"))
	p := contracts.Project{
		Slug:        r.FormValue("slug"),
		Title:       r.FormValue("title"),
		Description: r.FormValue("description"),
		Status:      contracts.ProjectStatus(r.FormValue("status")),
		Featured:    r.FormValue("featured") == "true",
		TechStack:   splitLines(r.FormValue("techStack"), ","),
		Highlights:  splitLines(r.FormValue("highlights"), "\n"),
		Order:       order,
		StartDate:   parseDate(r.FormValue("startDate")),
	}
	if v := r.FormValue("longDescription"); v != "" {
		p.LongDescription = &v
	}
	if v := r.FormValue("githubUrl"); v != "" {
		p.GitHubURL = &v
	}
	if v := r.FormValue("liveUrl"); v != "" {
		p.LiveURL = &v
	}
	if v := r.FormValue("endDate"); v != "" {
		t := parseDate(v)
		p.EndDate = &t
	}
	return p
}

func (h *Handler) loadDoc(r *http.Request) (*contracts.PortfolioDocument, error) {
	doc, _, err := h.loadDocWithSHA(r)
	return doc, err
}

func (h *Handler) loadDocWithSHA(r *http.Request) (*contracts.PortfolioDocument, string, error) {
	content, sha, err := h.gh.GetFile(r.Context(), "content/portfolio.json")
	if err != nil {
		return nil, "", err
	}
	var doc contracts.PortfolioDocument
	if content != nil {
		if err := unmarshalJSON(content, &doc); err != nil {
			return nil, "", err
		}
	}
	return &doc, sha, nil
}

func (h *Handler) renderPage(w http.ResponseWriter, name string, data any) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	if err := h.tmpl.ExecuteTemplate(w, name, data); err != nil {
		slog.Error("renderPage", "template", name, "error", err)
	}
}

func (h *Handler) renderFragment(w http.ResponseWriter, name string, data any) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	if err := h.tmpl.ExecuteTemplate(w, name, data); err != nil {
		slog.Error("renderFragment", "template", name, "error", err)
	}
}

func (h *Handler) renderError(w http.ResponseWriter, msg string, status int) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.WriteHeader(status)
	h.tmpl.ExecuteTemplate(w, "error_page.html", map[string]any{"Message": msg, "Status": status})
}

// ─── Pure helpers ─────────────────────────────────────────────────────────────

func strPtr(s string) *string {
	if s == "" {
		return nil
	}
	return &s
}

func splitLines(s, sep string) []string {
	var out []string
	for _, p := range strings.Split(s, sep) {
		if t := strings.TrimSpace(p); t != "" {
			out = append(out, t)
		}
	}
	return out
}

func parseDate(s string) time.Time {
	t, _ := time.Parse("2006-01-02", s)
	return t
}

func emptyDoc() contracts.PortfolioDocument {
	return contracts.PortfolioDocument{
		SchemaVersion: contracts.CurrentSchemaVersion,
		LastUpdatedAt: time.Now().UTC(),
		Profile:       contracts.Profile{Socials: []contracts.SocialLink{}},
		Skills:        []contracts.Skill{},
		Experience:    []contracts.Experience{},
		Education:     []contracts.Education{},
		ProjectRefs:   []contracts.ProjectRef{},
	}
}

// ─── Experience handlers ──────────────────────────────────────────────────────

func (h *Handler) AddExperience(w http.ResponseWriter, r *http.Request) {
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil {
		return
	}
	doc.Experience = append(doc.Experience, contracts.Experience{
		ID:         uuid.New().String(),
		Highlights: []string{},
		TechStack:  []string{},
	})
	doc.LastUpdatedAt = time.Now().UTC()
	content, _ := marshalIndentJSON(doc)
	h.gh.UpsertFile(r.Context(), "content/portfolio.json", "chore: add experience", content, sha)
	h.renderFragment(w, "experience_partial", map[string]any{"Doc": *doc})
}

func (h *Handler) UpdateExperience(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil {
		return
	}
	r.ParseForm()
	for i := range doc.Experience {
		if doc.Experience[i].ID != id {
			continue
		}
		doc.Experience[i].Role = r.FormValue("role")
		doc.Experience[i].Company = r.FormValue("company")
		doc.Experience[i].Description = r.FormValue("description")
		doc.Experience[i].TechStack = splitLines(r.FormValue("techStack"), ",")
		doc.Experience[i].Highlights = splitLines(r.FormValue("highlights"), "\n")
		doc.Experience[i].StartDate = parseDate(r.FormValue("startDate"))
		doc.Experience[i].CompanyURL = strPtr(r.FormValue("companyUrl"))
		if v := r.FormValue("endDate"); v != "" {
			t := parseDate(v)
			doc.Experience[i].EndDate = &t
		} else {
			doc.Experience[i].EndDate = nil
		}
		break
	}
	doc.LastUpdatedAt = time.Now().UTC()
	content, _ := marshalIndentJSON(doc)
	h.gh.UpsertFile(r.Context(), "content/portfolio.json",
		fmt.Sprintf("chore: update experience %s", id), content, sha)
	// Return updated card — re-render the full partial so ordering is preserved
	h.renderFragment(w, "experience_partial", map[string]any{"Doc": *doc})
}

func (h *Handler) DeleteExperience(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil {
		return
	}
	out := doc.Experience[:0]
	for _, e := range doc.Experience {
		if e.ID != id {
			out = append(out, e)
		}
	}
	doc.Experience = out
	doc.LastUpdatedAt = time.Now().UTC()
	content, _ := marshalIndentJSON(doc)
	h.gh.UpsertFile(r.Context(), "content/portfolio.json",
		fmt.Sprintf("chore: delete experience %s", id), content, sha)
	h.renderFragment(w, "experience_partial", map[string]any{"Doc": *doc})
}

// ─── Education handlers ───────────────────────────────────────────────────────

func (h *Handler) AddEducation(w http.ResponseWriter, r *http.Request) {
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil {
		return
	}
	doc.Education = append(doc.Education, contracts.Education{
		ID: uuid.New().String(),
	})
	doc.LastUpdatedAt = time.Now().UTC()
	content, _ := marshalIndentJSON(doc)
	h.gh.UpsertFile(r.Context(), "content/portfolio.json", "chore: add education", content, sha)
	h.renderFragment(w, "education_partial", map[string]any{"Doc": *doc})
}

func (h *Handler) UpdateEducation(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil {
		return
	}
	r.ParseForm()
	for i := range doc.Education {
		if doc.Education[i].ID != id {
			continue
		}
		doc.Education[i].Degree = r.FormValue("degree")
		doc.Education[i].Field = r.FormValue("field")
		doc.Education[i].Institution = r.FormValue("institution")
		doc.Education[i].StartDate = parseDate(r.FormValue("startDate"))
		doc.Education[i].InstitutionURL = strPtr(r.FormValue("institutionUrl"))
		if v := r.FormValue("endDate"); v != "" {
			t := parseDate(v)
			doc.Education[i].EndDate = &t
		} else {
			doc.Education[i].EndDate = nil
		}
		break
	}
	doc.LastUpdatedAt = time.Now().UTC()
	content, _ := marshalIndentJSON(doc)
	h.gh.UpsertFile(r.Context(), "content/portfolio.json",
		fmt.Sprintf("chore: update education %s", id), content, sha)
	h.renderFragment(w, "education_partial", map[string]any{"Doc": *doc})
}

func (h *Handler) DeleteEducation(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	doc, sha, err := h.loadDocWithSHA(r)
	if err != nil {
		return
	}
	out := doc.Education[:0]
	for _, e := range doc.Education {
		if e.ID != id {
			out = append(out, e)
		}
	}
	doc.Education = out
	doc.LastUpdatedAt = time.Now().UTC()
	content, _ := marshalIndentJSON(doc)
	h.gh.UpsertFile(r.Context(), "content/portfolio.json",
		fmt.Sprintf("chore: delete education %s", id), content, sha)
	h.renderFragment(w, "education_partial", map[string]any{"Doc": *doc})
}
