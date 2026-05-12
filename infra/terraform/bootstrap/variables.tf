# ── GitHub App auth — injected by Doppler, never in tfvars ───────────────────

variable "github_app_id" {
  description = "GitHub App ID. Doppler: GITHUB_APP_ID → TF_VAR_github_app_id."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[0-9]+$", var.github_app_id))
    error_message = "github_app_id must be a numeric string (the App's integer ID)."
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
  description = "GitHub App private key (full PEM content). Doppler: GITHUB_APP_PEM_FILE → TF_VAR_github_app_pem_file."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("-----BEGIN RSA PRIVATE KEY-----|-----BEGIN PRIVATE KEY-----", var.github_app_pem_file))
    error_message = "github_app_pem_file must be a valid PEM private key (include full -----BEGIN...KEY----- content)."
  }
}

variable "github_owner" {
  description = "GitHub username or organization. Set in bootstrap.auto.tfvars — not sensitive."
  type        = string

  validation {
    condition     = length(var.github_owner) > 0
    error_message = "github_owner must not be empty."
  }
}

variable "revalidate_secret" {
  description = "ISR webhook secret. Doppler: REVALIDATE_SECRET → TF_VAR_revalidate_secret. Provisioned as Actions secret on portfolio-content."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.revalidate_secret) >= 32
    error_message = "revalidate_secret must be at least 32 characters. Generate with: openssl rand -hex 32"
  }
}
