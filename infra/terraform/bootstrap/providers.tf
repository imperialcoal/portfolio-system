terraform {
  required_version = "1.15.0"

  required_providers {
    github = {
      source  = "integrations/github"
      version = "6.12.1"
    }
  }

  backend "remote" {
    organization = "imperialcoal"
    workspaces {
      name = "portfolio-bootstrap"
    }
  }
}

# ── GitHub provider — App auth ─────────────────────────────────────────────────
# Authenticates as a GitHub App installation rather than a personal token.
#
# Benefits over PAT:
#   - Machine identity: not tied to any human account
#   - Short-lived installation tokens (auto-rotated by GitHub)
#   - Scoped permissions: only what the App was granted
#   - Auditable: all actions logged under the App identity
#
# Required Doppler secrets (terraform config):
#   GITHUB_APP_ID              → TF_VAR_github_app_id
#   GITHUB_APP_INSTALLATION_ID → TF_VAR_github_app_installation_id
#   GITHUB_APP_PEM_FILE        → TF_VAR_github_app_pem_file
#
# See docs/secrets/github-app-setup.md for how to create and configure the App.

provider "github" {
  owner = var.github_owner

  app_auth {
    id              = var.github_app_id
    installation_id = var.github_app_installation_id
    pem_file        = var.github_app_pem_file
  }
}
