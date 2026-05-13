# Read outputs from the bootstrap state.
data "terraform_remote_state" "bootstrap" {
  backend = "remote"
  config = {
    organization = "imperialcoal"
    workspaces   = { name = "portfolio-bootstrap" }
  }
}

module "shared" {
  source = "../modules/shared"

  portfolio_url = "https://${var.vercel_portfolio_domain}"
  github_owner  = var.github_owner
}

locals {
  content_repo_name = data.terraform_remote_state.bootstrap.outputs.portfolio_content_repo_name
  portfolio_url     = module.shared.portfolio_url_normalized
  github_owner      = module.shared.github_owner_normalized
  content_branch    = module.shared.content_repo_branch
}

# ── Dev branch — portfolio-system ────────────────────────────────────────────
# The dev branch is created here in platform, not bootstrap.
#
# Rationale: bootstrap creates portfolio-system with auto_init = false (empty).
# An empty repo has no commits, so no branch can be created until after the
# developer's first push to main. Platform runs after that push, so it has
# a valid main SHA to branch from.
#
# Branch protection on the dev pattern is managed by bootstrap and activates
# automatically when this branch is created.
resource "github_branch" "portfolio_system_dev" {
  repository    = data.terraform_remote_state.bootstrap.outputs.portfolio_system_repo_name
  branch        = "dev"
  source_branch = "main"
}

resource "github_branch_protection" "portfolio_system_dev" {
  repository_id = data.terraform_remote_state.bootstrap.outputs.portfolio_system_repo_name

  pattern                         = "dev"
  allows_force_pushes             = false
  allows_deletions                = false
  require_signed_commits          = true
  required_linear_history         = true
  require_conversation_resolution = true
  lock_branch                     = false

  depends_on = [github_branch.portfolio_system_dev]
}

module "railway" {
  source = "../modules/railway"

  github_owner               = local.github_owner
  portfolio_system_branch    = var.portfolio_system_branch
  admin_secret               = var.admin_secret
  github_app_id              = var.github_app_id
  github_app_installation_id = var.github_app_installation_id
  github_app_pem_file        = var.github_app_pem_file
  content_repo_owner         = local.github_owner
  content_repo_name          = local.content_repo_name
  content_repo_branch        = local.content_branch
  portfolio_url              = local.portfolio_url
  railway_custom_domain      = var.railway_custom_domain
}

module "vercel" {
  source = "../modules/vercel"

  github_owner                = local.github_owner
  portfolio_content_repo_name = local.content_repo_name
  revalidate_secret           = var.revalidate_secret
}

# ── PORTFOLIO_URL Actions secret on portfolio-content ─────────────────────────
# Platform owns this because platform knows the real Vercel URL.
# One platform apply updates Railway env, Vercel env, and this secret atomically.

resource "github_actions_secret" "content_portfolio_url" {
  repository  = local.content_repo_name
  secret_name = "PORTFOLIO_URL"
  value       = local.portfolio_url # pragma: allowlist secret
}
