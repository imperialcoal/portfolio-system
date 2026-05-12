# PREREQUISITE: Railway GitHub App must be installed and granted access to
# portfolio-system before applying the platform root module.
# https://railway.com/account
#
# Railway auto-creates a "production" environment on project creation.
# Never declare a railway_environment resource — it will conflict.

resource "railway_project" "portfolio" {
  name = "portfolio-system"

  lifecycle {
    prevent_destroy = true
  }
}

resource "railway_service" "builder" {
  name       = "portfolio-builder"
  project_id = railway_project.portfolio.id

  source_repo        = "github.com/${var.github_owner}/portfolio-system"
  source_repo_branch = var.portfolio_system_branch

  lifecycle {
    prevent_destroy = true
  }
}

# All env vars injected into the builder container at runtime.
# The builder uses GITHUB_APP_* to mint short-lived installation tokens
# dynamically — no long-lived PAT is stored anywhere.
resource "railway_variable" "builder_vars" {
  for_each = {
    ADMIN_SECRET               = var.admin_secret
    GITHUB_APP_ID              = var.github_app_id
    GITHUB_APP_INSTALLATION_ID = var.github_app_installation_id
    GITHUB_APP_PEM_FILE        = var.github_app_pem_file
    CONTENT_REPO_OWNER         = var.content_repo_owner
    CONTENT_REPO_NAME          = var.content_repo_name
    CONTENT_REPO_BRANCH        = var.content_repo_branch
    PORTFOLIO_URL              = var.portfolio_url
    ENV                        = "production"
  }

  name           = each.key
  value          = each.value
  environment_id = railway_project.portfolio.default_environment.id
  service_id     = railway_service.builder.id
}

resource "railway_custom_domain" "builder" {
  count = var.railway_custom_domain != "" ? 1 : 0

  domain         = var.railway_custom_domain
  service_id     = railway_service.builder.id
  environment_id = railway_project.portfolio.default_environment.id
}
