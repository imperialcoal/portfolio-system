terraform {
  required_version = ">= 1.7.0"

  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
    railway = {
      source  = "terraform-community-providers/railway"
      version = "~> 0.3"
    }
    vercel = {
      source  = "vercel/vercel"
      version = "~> 1.11"
    }
  }
}

# ─── Providers ────────────────────────────────────────────────────────────────

provider "github" {
  token = var.github_token
  owner = var.github_owner
}

provider "railway" {
  token = var.railway_token
}

provider "vercel" {
  api_token = var.vercel_token
  team      = var.vercel_team_id
}

# ─── GitHub Repos ─────────────────────────────────────────────────────────────

resource "github_repository" "portfolio_system" {
  name        = "portfolio-system"
  description = "Portfolio builder (Go+HTMX) + public portfolio page (Next.js) monorepo"
  visibility  = "private"
  auto_init   = false

  has_issues   = true
  has_projects = false
  has_wiki     = false

  lifecycle { prevent_destroy = true }
}

resource "github_repository" "portfolio_content" {
  name        = "portfolio-content"
  description = "Git CMS for portfolio content"
  visibility  = "public"
  auto_init   = true

  has_issues   = false
  has_projects = false
  has_wiki     = false

  lifecycle { prevent_destroy = true }
}

resource "github_branch_protection" "content_main" {
  repository_id       = github_repository.portfolio_content.node_id
  pattern             = "main"
  allows_force_pushes = false
  allows_deletions    = false
}

# ─── Railway — Go+HTMX builder ────────────────────────────────────────────────
# The entire builder (frontend + backend) is a single Dockerized Go service.

resource "railway_project" "portfolio" {
  name = "portfolio-system"
}

resource "railway_environment" "production" {
  name       = "production"
  project_id = railway_project.portfolio.id
}

resource "railway_service" "builder" {
  name       = "portfolio-builder"
  project_id = railway_project.portfolio.id

  source_repo = "github.com/${var.github_owner}/portfolio-system"

  config = {
    root_directory  = "builder"
    dockerfile_path = "builder/Dockerfile"
  }
}

resource "railway_variable" "builder_vars" {
  for_each = {
    ADMIN_SECRET                           = var.admin_secret
    GITHUB_PORTFOLIO_CONTENT_READ_TOKEN = var.github_content_builder_token
    CONTENT_REPO_OWNER                     = var.github_owner
    CONTENT_REPO_NAME                      = github_repository.portfolio_content.name
    CONTENT_REPO_BRANCH                    = "main"
    PORTFOLIO_URL                          = "https://${var.vercel_portfolio_domain}"
    ENV                                    = "production"
  }

  name           = each.key
  value          = each.value
  project_id     = railway_project.portfolio.id
  environment_id = railway_environment.production.id
  service_id     = railway_service.builder.id
}

resource "railway_custom_domain" "builder" {
  count          = var.railway_custom_domain != "" ? 1 : 0
  domain         = var.railway_custom_domain
  service_id     = railway_service.builder.id
  environment_id = railway_environment.production.id
}

# ─── Vercel — Portfolio page (public, read-only) ──────────────────────────────
# The builder UI is gone from Vercel. Only the public portfolio page remains.

resource "vercel_project" "portfolio" {
  name      = "portfolio"
  framework = "nextjs"

  git_repository = {
    type = "github"
    repo = "${var.github_owner}/portfolio-system"
  }

  root_directory   = "apps/portfolio"
  install_command  = "pnpm install"
  build_command    = "pnpm --filter @portfolio/contracts build && pnpm --filter @portfolio/portfolio build"
  output_directory = "apps/portfolio/.next"
}

resource "vercel_project_environment_variable" "portfolio_vars" {
  for_each = {
    CONTENT_REPO_OWNER                     = var.github_owner
    CONTENT_REPO_NAME                      = github_repository.portfolio_content.name
    CONTENT_REPO_BRANCH                    = "main"
    GITHUB_PORTFOLIO_CONTENT_READ_TOKEN = var.github_content_read_token
    REVALIDATE_SECRET                      = var.revalidate_secret
  }

  project_id = vercel_project.portfolio.id
  key        = each.key
  value      = each.value
  target     = ["production", "preview"]
}
