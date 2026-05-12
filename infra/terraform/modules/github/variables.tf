variable "github_owner" {
  description = "GitHub username or organization (e.g. imperialcoal)"
  type        = string

  validation {
    condition     = length(var.github_owner) > 0
    error_message = "github_owner must not be empty."
  }
}

variable "revalidate_secret" {
  description = "ISR webhook secret — provisioned as REVALIDATE_SECRET Actions secret on portfolio-content"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.revalidate_secret) >= 32
    error_message = "revalidate_secret must be at least 32 characters. Generate with: openssl rand -hex 32"
  }
}
