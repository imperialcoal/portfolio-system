variable "github_owner" {
  description = "GitHub username or organization"
  type        = string

  validation {
    condition     = length(var.github_owner) > 0
    error_message = "github_owner must not be empty."
  }
}

variable "portfolio_content_repo_name" {
  description = "Name of the portfolio-content repo (sourced from bootstrap remote state)"
  type        = string

  validation {
    condition     = length(var.portfolio_content_repo_name) > 0
    error_message = "portfolio_content_repo_name must not be empty."
  }
}

variable "revalidate_secret" {
  description = "Secret for the /api/revalidate ISR webhook on the portfolio page"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.revalidate_secret) >= 32
    error_message = "revalidate_secret must be at least 32 characters. Generate with: openssl rand -hex 32"
  }
}
