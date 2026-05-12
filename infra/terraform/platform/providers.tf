terraform {
  required_version = "1.15.0"

  required_providers {
    github = {
      source  = "integrations/github"
      version = "6.12.1"
    }
    railway = {
      source  = "terraform-community-providers/railway"
      version = "0.6.2"
    }
    vercel = {
      source  = "vercel/vercel"
      version = "5.1.2"
    }
  }

  backend "remote" {
    organization = "imperialcoal"
    workspaces {
      name = "portfolio-platform"
    }
  }
}

# ── GitHub provider — App auth ─────────────────────────────────────────────────
# Same App credentials as bootstrap. The App is installed once on the account;
# both root modules use the same App ID and installation ID.
# See docs/secrets/github-app-setup.md.

provider "github" {
  owner = var.github_owner

  app_auth {
    id              = var.github_app_id
    installation_id = var.github_app_installation_id
    pem_file        = var.github_app_pem_file
  }
}

provider "railway" {
  token = var.railway_token
}

# vercel_team_id empty string → null prevents the provider from sending
# an explicit empty team field in API requests for personal accounts.
provider "vercel" {
  api_token = var.vercel_token
  team      = var.vercel_team_id != "" ? var.vercel_team_id : null
}
