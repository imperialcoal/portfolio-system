# PREREQUISITE: Vercel GitHub App must be installed and granted access to
# portfolio-system before applying the platform root module.
# https://vercel.com/imperialcoals-projects/~/integrations
#
# Auth note: the portfolio page reads from the public portfolio-content repo
# via raw.githubusercontent.com — no GitHub token is required. The content
# repo is public by design so recruiters can always access the portfolio page.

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

  lifecycle {
    prevent_destroy = true
  }
}

resource "vercel_project_environment_variable" "portfolio_vars" {
  for_each = {
    CONTENT_REPO_OWNER  = var.github_owner
    CONTENT_REPO_NAME   = var.portfolio_content_repo_name
    CONTENT_REPO_BRANCH = "main"
    REVALIDATE_SECRET   = var.revalidate_secret
  }

  project_id = vercel_project.portfolio.id
  key        = each.key
  value      = each.value
  target     = ["production", "preview"]
  sensitive  = true
}
