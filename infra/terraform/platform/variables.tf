# ── GitHub App auth — injected by Doppler, never in tfvars ───────────────────

variable "github_app_id" {
  description = "GitHub App ID. Doppler: GITHUB_APP_ID → TF_VAR_github_app_id."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[0-9]+$", var.github_app_id))
    error_message = "github_app_id must be a numeric string."
  }
}

variable "github_app_installation_id" {
  description = "GitHub App installation ID. Doppler: GITHUB_APP_INSTALLATION_ID → TF_VAR_github_app_installation_id."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[0-9]+$", var.github_app_installation_id))
    error_message = "github_app_installation_id must be a numeric string."
  }
}

variable "github_app_pem_file" {
  description = "GitHub App private key (full PEM). Doppler: GITHUB_APP_PEM_FILE → TF_VAR_github_app_pem_file."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("-----BEGIN RSA PRIVATE KEY-----|-----BEGIN PRIVATE KEY-----", var.github_app_pem_file))
    error_message = "github_app_pem_file must be a valid PEM private key."
  }
}

# ── Provider auth (Railway + Vercel) — injected by Doppler ───────────────────

variable "railway_token" {
  description = "Railway API token. Doppler: RAILWAY_TERRAFORM_TOKEN → TF_VAR_railway_token."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.railway_token) > 0
    error_message = "railway_token must not be empty."
  }
}

variable "vercel_token" {
  description = "Vercel API token. Doppler: VERCEL_TERRAFORM_TOKEN → TF_VAR_vercel_token."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.vercel_token) > 0
    error_message = "vercel_token must not be empty."
  }
}

# ── Application secrets — injected by Doppler, never in tfvars ───────────────

variable "admin_secret" {
  description = "Admin password for the builder login form. Doppler: ADMIN_SECRET → TF_VAR_admin_secret."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.admin_secret) >= 32
    error_message = "admin_secret must be at least 32 characters. Generate with: openssl rand -hex 32"
  }
}

variable "revalidate_secret" {
  description = "ISR webhook secret. Doppler: REVALIDATE_SECRET → TF_VAR_revalidate_secret."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.revalidate_secret) >= 32
    error_message = "revalidate_secret must be at least 32 characters. Generate with: openssl rand -hex 32"
  }
}

# ── Non-secret config — set in platform.auto.tfvars, committed to git ─────────

variable "github_owner" {
  description = "GitHub username or organization"
  type        = string

  validation {
    condition     = length(var.github_owner) > 0
    error_message = "github_owner must not be empty."
  }
}

variable "vercel_team_id" {
  description = "Vercel team ID. Empty string for personal accounts (provider receives null)."
  type        = string
  default     = ""
}

variable "vercel_portfolio_domain" {
  description = "Vercel-assigned or custom domain for the public portfolio."
  type        = string

  validation {
    condition     = length(var.vercel_portfolio_domain) > 0
    error_message = "vercel_portfolio_domain must not be empty."
  }
}

variable "portfolio_system_branch" {
  description = "Branch Railway deploys from"
  type        = string
  default     = "main"
}

variable "railway_custom_domain" {
  description = "Optional custom domain for the Railway builder. Empty string to skip."
  type        = string
  default     = ""
}
