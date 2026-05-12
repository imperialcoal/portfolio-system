variable "portfolio_url" {
  description = "Public portfolio URL — will be normalized (trailing slash stripped)"
  type        = string

  validation {
    condition     = can(regex("^https://", var.portfolio_url))
    error_message = "portfolio_url must start with https://"
  }
}

variable "github_owner" {
  description = "GitHub username or organization — will be normalized (lowercased, trimmed)"
  type        = string

  validation {
    condition     = length(trimspace(var.github_owner)) > 0
    error_message = "github_owner must not be empty."
  }
}
