// Package contracts mirrors the TypeScript @portfolio/contracts package.
// Any change to packages/contracts/src/index.ts MUST be reflected here.
// Schema version: 1.0.0
package contracts

import "time"

// ─── Primitives ──────────────────────────────────────────────────────────────

const CurrentSchemaVersion = "1.0.0"

// ─── Profile ─────────────────────────────────────────────────────────────────

type SocialPlatform string

const (
	PlatformGitHub   SocialPlatform = "github"
	PlatformLinkedIn SocialPlatform = "linkedin"
	PlatformTwitter  SocialPlatform = "twitter"
	PlatformBluesky  SocialPlatform = "bluesky"
	PlatformWebsite  SocialPlatform = "website"
	PlatformEmail    SocialPlatform = "email"
)

type SocialLink struct {
	Platform SocialPlatform `json:"platform"`
	URL      string         `json:"url"`
	Label    string         `json:"label"`
}

type Profile struct {
	Name             string       `json:"name"`
	Title            string       `json:"title"`
	Tagline          string       `json:"tagline"`
	Bio              string       `json:"bio"`
	AvatarURL        *string      `json:"avatarUrl,omitempty"`
	Location         *string      `json:"location,omitempty"`
	AvailableForWork bool         `json:"availableForWork"`
	Socials          []SocialLink `json:"socials"`
}

// ─── Skills ──────────────────────────────────────────────────────────────────

type SkillLevel string

const (
	SkillLevelLearning   SkillLevel = "learning"
	SkillLevelProficient SkillLevel = "proficient"
	SkillLevelExpert     SkillLevel = "expert"
)

type Skill struct {
	ID                string     `json:"id"`
	Name              string     `json:"name"`
	Category          string     `json:"category"`
	Level             SkillLevel `json:"level"`
	YearsOfExperience *int       `json:"yearsOfExperience,omitempty"`
}

// ─── Experience ──────────────────────────────────────────────────────────────

type Experience struct {
	ID          string     `json:"id"`
	Company     string     `json:"company"`
	Role        string     `json:"role"`
	StartDate   time.Time  `json:"startDate"`
	EndDate     *time.Time `json:"endDate,omitempty"`
	Description string     `json:"description"`
	Highlights  []string   `json:"highlights"`
	TechStack   []string   `json:"techStack"`
	CompanyURL  *string    `json:"companyUrl,omitempty"`
}

// ─── Projects ────────────────────────────────────────────────────────────────

type ProjectStatus string

const (
	ProjectStatusActive     ProjectStatus = "active"
	ProjectStatusArchived   ProjectStatus = "archived"
	ProjectStatusInProgress ProjectStatus = "in-progress"
	ProjectStatusOnHold     ProjectStatus = "on-hold"
)

type Project struct {
	ID              string        `json:"id"`
	Slug            string        `json:"slug"`
	Title           string        `json:"title"`
	Description     string        `json:"description"`
	LongDescription *string       `json:"longDescription,omitempty"`
	Status          ProjectStatus `json:"status"`
	Featured        bool          `json:"featured"`
	TechStack       []string      `json:"techStack"`
	GitHubURL       *string       `json:"githubUrl,omitempty"`
	LiveURL         *string       `json:"liveUrl,omitempty"`
	ImageURL        *string       `json:"imageUrl,omitempty"`
	StartDate       time.Time     `json:"startDate"`
	EndDate         *time.Time    `json:"endDate,omitempty"`
	Highlights      []string      `json:"highlights"`
	Order           int           `json:"order"`
}

// ─── Education ───────────────────────────────────────────────────────────────

type Education struct {
	ID             string     `json:"id"`
	Institution    string     `json:"institution"`
	Degree         string     `json:"degree"`
	Field          string     `json:"field"`
	StartDate      time.Time  `json:"startDate"`
	EndDate        *time.Time `json:"endDate,omitempty"`
	Description    *string    `json:"description,omitempty"`
	InstitutionURL *string    `json:"institutionUrl,omitempty"`
}

// ─── Root Portfolio Document ──────────────────────────────────────────────────

type ProjectRef struct {
	ID       string `json:"id"`
	Slug     string `json:"slug"`
	Title    string `json:"title"`
	Featured bool   `json:"featured"`
	Order    int    `json:"order"`
}

type PortfolioDocument struct {
	SchemaVersion string       `json:"schemaVersion"`
	LastUpdatedAt time.Time    `json:"lastUpdatedAt"`
	LastCommitSha *string      `json:"lastCommitSha,omitempty"`
	Profile       Profile      `json:"profile"`
	Skills        []Skill      `json:"skills"`
	Experience    []Experience `json:"experience"`
	Education     []Education  `json:"education"`
	ProjectRefs   []ProjectRef `json:"projectRefs"`
}

// ─── API Types ────────────────────────────────────────────────────────────────

type APIResponse[T any] struct {
	OK    bool    `json:"ok"`
	Data  *T      `json:"data,omitempty"`
	Error *string `json:"error,omitempty"`
	Code  *string `json:"code,omitempty"`
}

func SuccessResponse[T any](data T) APIResponse[T] {
	return APIResponse[T]{OK: true, Data: &data}
}

func ErrorResponse[T any](message, code string) APIResponse[T] {
	return APIResponse[T]{OK: false, Error: &message, Code: &code}
}

type UpdatePortfolioRequest struct {
	Document      PortfolioDocument `json:"document"`
	CommitMessage *string           `json:"commitMessage,omitempty"`
}

type UpsertProjectRequest struct {
	Project       Project `json:"project"`
	CommitMessage *string `json:"commitMessage,omitempty"`
}

type DeleteProjectRequest struct {
	Slug          string  `json:"slug"`
	CommitMessage *string `json:"commitMessage,omitempty"`
}
