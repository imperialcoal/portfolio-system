# ─── GitHub ───────────────────────────────────────────────────────────────────

variable "github_token" {
  description = "GitHub PAT with repo and admin:repo_hook permissions"
  type        = string
  sensitive   = true
}

variable "github_owner" {
  description = "GitHub username or organization name"
  type        = string
}

variable "github_content_builder_token" {
  description = "Fine-grained GitHub PAT with contents:write on portfolio-content"
  type        = string
  sensitive   = true
}

variable "github_content_read_token" {
  description = "Fine-grained GitHub PAT with contents:read on portfolio-content (for Vercel ISR)"
  type        = string
  sensitive   = true
}

# ─── Railway ──────────────────────────────────────────────────────────────────

variable "railway_token" {
  description = "Railway API token"
  type        = string
  sensitive   = true
}

variable "railway_service_domain" {
  description = "Railway-assigned domain for the builder, e.g. portfolio-builder.up.railway.app"
  type        = string
}

variable "railway_custom_domain" {
  description = "Optional custom domain for the Railway builder service"
  type        = string
  default     = ""
}

# ─── Vercel ───────────────────────────────────────────────────────────────────

variable "vercel_token" {
  description = "Vercel API token"
  type        = string
  sensitive   = true
}

variable "vercel_team_id" {
  description = "Vercel team ID (empty for personal accounts)"
  type        = string
  default     = ""
}

variable "vercel_portfolio_domain" {
  description = "Production domain for the public portfolio Vercel deployment"
  type        = string
}

# ─── Secrets ──────────────────────────────────────────────────────────────────

variable "admin_secret" {
  description = "Admin password for the builder login form"
  type        = string
  sensitive   = true
}

variable "revalidate_secret" {
  description = "Secret for the /api/revalidate ISR webhook on the portfolio app"
  type        = string
  sensitive   = true
}
