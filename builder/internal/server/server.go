// Package server wires up the chi router for the Go+HTMX portfolio builder.
package server

import (
	"html/template"
	"io/fs"
	"net/http"

	"github.com/go-chi/chi/v5"
	"github.com/go-chi/chi/v5/middleware"
	"github.com/go-chi/httprate"
	"github.com/imperialcoal/portfolio-system/builder/internal/config"
	"github.com/imperialcoal/portfolio-system/builder/internal/github"
	"github.com/imperialcoal/portfolio-system/builder/internal/handlers"
)

// New builds the HTTP handler. templateFS and staticFS are embedded filesystems
// declared in builder/embed.go (package main) and passed in from main().
func New(cfg *config.Config, templateFS fs.FS, staticFS fs.FS) http.Handler {
	tmpl := template.Must(
		template.New("").
			Funcs(handlers.TemplateFuncs()).
			ParseFS(templateFS, "internal/templates/*.html"),
	)

	r := chi.NewRouter()
	r.Use(middleware.RequestID)
	r.Use(middleware.RealIP)
	r.Use(middleware.Logger)
	r.Use(middleware.Recoverer)
	r.Use(middleware.CleanPath)
	r.Use(middleware.Compress(5))
	r.Use(httprate.LimitByIP(120, 1))

	// Static assets
	staticSub, _ := fs.Sub(staticFS, "static")
	r.Handle("/static/*", http.StripPrefix("/static/", http.FileServer(http.FS(staticSub))))

	ghClient, err := github.NewClient(
		cfg.GitHubAppID,
		cfg.GitHubAppInstallationID,
		cfg.GitHubAppPEMFile,
		cfg.ContentRepoOwner,
		cfg.ContentRepoName,
		cfg.ContentRepoBranch,
	)
	if err != nil {
		panic("failed to initialize GitHub client: " + err.Error())
	}
	h := handlers.New(cfg, ghClient, tmpl)

	// ── Public routes ─────────────────────────────────────────────────────────
	r.Get("/health", h.Health)
	r.Get("/login", h.LoginPage)
	r.Post("/login", h.LoginSubmit)
	r.Post("/logout", h.Logout)

	// ── Protected routes ──────────────────────────────────────────────────────
	r.Group(func(r chi.Router) {
		r.Use(SessionAuthMiddleware(cfg.AdminSecret))

		r.Get("/", func(w http.ResponseWriter, r *http.Request) {
			http.Redirect(w, r, "/dashboard", http.StatusFound)
		})

		// Full-page dashboard routes
		r.Get("/dashboard", h.DashboardOverview)
		r.Get("/dashboard/profile", h.DashboardProfile)
		r.Get("/dashboard/skills", h.DashboardSkills)
		r.Get("/dashboard/experience", h.DashboardExperience)
		r.Get("/dashboard/projects", h.DashboardProjects)
		r.Get("/dashboard/projects/new", h.DashboardProjectNew)
		r.Get("/dashboard/projects/{slug}", h.DashboardProjectEdit)
		r.Get("/dashboard/education", h.DashboardEducation)

		// Portfolio init
		r.Post("/api/portfolio/initialize", h.InitializeContentRepo)

		// Profile
		r.Put("/api/portfolio/profile", h.UpdateProfile)
		r.Post("/api/portfolio/profile/socials/add", h.AddSocial)
		r.Delete("/api/portfolio/profile/socials/{index}", h.RemoveSocial)

		// Skills
		r.Post("/api/portfolio/skills/add", h.AddSkill)
		r.Put("/api/portfolio/skills/{id}", h.UpdateSkill)
		r.Delete("/api/portfolio/skills/{id}", h.DeleteSkill)

		// Experience
		r.Post("/api/portfolio/experience/add", h.AddExperience)
		r.Put("/api/portfolio/experience/{id}", h.UpdateExperience)
		r.Delete("/api/portfolio/experience/{id}", h.DeleteExperience)

		// Education
		r.Post("/api/portfolio/education/add", h.AddEducation)
		r.Put("/api/portfolio/education/{id}", h.UpdateEducation)
		r.Delete("/api/portfolio/education/{id}", h.DeleteEducation)

		// Projects
		r.Post("/api/projects", h.CreateProject)
		r.Put("/api/projects/{slug}", h.UpsertProject)
		r.Delete("/api/projects/{slug}", h.DeleteProject)
	})

	return r
}

// SessionAuthMiddleware validates the admin_token session cookie.
// For HTMX requests it returns HX-Redirect instead of a full redirect.
func SessionAuthMiddleware(secret string) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			cookie, err := r.Cookie("admin_token")
			if err != nil || cookie.Value != secret {
				if r.Header.Get("HX-Request") == "true" {
					w.Header().Set("HX-Redirect", "/login")
					w.WriteHeader(http.StatusUnauthorized)
					return
				}
				http.Redirect(w, r, "/login?from="+r.URL.Path, http.StatusFound)
				return
			}
			next.ServeHTTP(w, r)
		})
	}
}
