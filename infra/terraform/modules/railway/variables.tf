variable "github_owner" {
  description = "GitHub username or organization"
  type        = string

  validation {
    condition     = length(var.github_owner) > 0
    error_message = "github_owner must not be empty."
  }
}

variable "portfolio_system_branch" {
  description = "Branch Railway deploys from"
  type        = string
  default     = "main"
}

variable "admin_secret" {
  description = "Admin password for the builder login form"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.admin_secret) >= 32
    error_message = "admin_secret must be at least 32 characters. Generate with: openssl rand -hex 32"
  }
}

# GitHub App credentials — injected into the Railway container at runtime.
# The Go builder uses these to mint short-lived installation tokens.

variable "github_app_id" {
  description = "GitHub App numeric ID — injected as GITHUB_APP_ID env var into the builder container"
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[0-9]+$", var.github_app_id))
    error_message = "github_app_id must be a numeric string."
  }
}

variable "github_app_installation_id" {
  description = "GitHub App installation ID — injected as GITHUB_APP_INSTALLATION_ID"
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[0-9]+$", var.github_app_installation_id))
    error_message = "github_app_installation_id must be a numeric string."
  }
}

variable "github_app_pem_file" {
  description = "GitHub App private key (full PEM) — injected as GITHUB_APP_PEM_FILE"
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("-----BEGIN RSA PRIVATE KEY-----|-----BEGIN PRIVATE KEY-----", var.github_app_pem_file))
    error_message = "github_app_pem_file must be a valid PEM private key."
  }
}

variable "content_repo_owner" {
  description = "GitHub owner of the portfolio-content repo"
  type        = string

  validation {
    condition     = length(var.content_repo_owner) > 0
    error_message = "content_repo_owner must not be empty."
  }
}

variable "content_repo_name" {
  description = "Name of the portfolio-content repo (sourced from bootstrap remote state)"
  type        = string

  validation {
    condition     = length(var.content_repo_name) > 0
    error_message = "content_repo_name must not be empty."
  }
}

variable "content_repo_branch" {
  description = "Branch to read/write content on"
  type        = string
  default     = "main"
}

variable "portfolio_url" {
  description = "Public URL of the portfolio page — shown as a link in the builder sidebar"
  type        = string

  validation {
    condition     = can(regex("^https://", var.portfolio_url))
    error_message = "portfolio_url must start with https://"
  }
}

variable "railway_custom_domain" {
  description = "Optional custom domain for the Railway builder. Leave empty to skip."
  type        = string
  default     = ""
}
