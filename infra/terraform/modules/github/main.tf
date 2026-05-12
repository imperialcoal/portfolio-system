# ── Repositories ──────────────────────────────────────────────────────────────

resource "github_repository" "portfolio_system" {
  name        = "portfolio-system"
  description = "Portfolio builder (Go+HTMX) + public portfolio page (Next.js) monorepo"
  visibility  = "public"
  auto_init   = false
  # auto_init = false is intentional and critical.
  #
  # auto_init = true causes GitHub to create an initial commit (README) that has
  # no relationship to the developer's local git history. Combined with
  # require_signed_commits, required_linear_history, and allows_force_pushes=false,
  # this creates an impossible push situation: can't force push, can't merge
  # (linear history required), can't fast-forward (unrelated histories).
  #
  # auto_init = false creates an empty repository with no commits.
  # An empty repo accepts any push as a clean fast-forward. No conflicts.
  # The developer's first push becomes the repo's first commit.

  has_issues   = true
  has_projects = false
  has_wiki     = false

  delete_branch_on_merge = true
  allow_auto_merge       = true
  archive_on_destroy     = true
  # archive_on_destroy = true is intentional.
  # GitHub App authentication cannot hard-delete repositories via the API in
  # provider v6.x — the delete endpoint requires owner-level OAuth, not an
  # App installation token. Archiving on destroy is the correct approach:
  # it preserves history, prevents accidental data loss, and is reversible.
  # To permanently delete: archive via Terraform, then delete from GitHub UI.

  topics = ["go", "htmx", "nextjs", "terraform", "portfolio", "railway", "vercel"]

  lifecycle {
    prevent_destroy = true
  }
}

resource "github_repository" "portfolio_content" {
  name        = "portfolio-content"
  description = "Git CMS for portfolio content — written by the portfolio builder, read by the portfolio page"
  visibility  = "public"
  auto_init   = true

  has_issues   = false
  has_projects = false
  has_wiki     = false

  delete_branch_on_merge = true
  allow_auto_merge       = true
  archive_on_destroy     = true
  # See portfolio_system above — same rationale applies.

  topics = ["git-cms", "portfolio", "content"]

  lifecycle {
    prevent_destroy = true
  }
}

# ── Vulnerability alerts ──────────────────────────────────────────────────────
# vulnerability_alerts inline attribute is deprecated in provider 6.x.
# Use standalone resources instead — allows independent management and cleaner diffs.

resource "github_repository_vulnerability_alerts" "portfolio_system" {
  repository = github_repository.portfolio_system.name
  enabled    = true
}

resource "github_repository_vulnerability_alerts" "portfolio_content" {
  repository = github_repository.portfolio_content.name
  enabled    = true
}

# ── Branches ──────────────────────────────────────────────────────────────────
# Terraform provisions long-lived branches (main, dev).
# Feature branches (feature/*, fix/*, chore/*) are created by developers via git.

resource "github_branch" "portfolio_system_dev" {
  repository = github_repository.portfolio_system.name
  branch     = "dev"
}

# ── Branch protection — portfolio-system ──────────────────────────────────────

resource "github_branch_protection" "portfolio_system_main" {
  repository_id = github_repository.portfolio_system.node_id
  pattern       = "main"

  allows_force_pushes             = false
  allows_deletions                = false
  require_signed_commits          = true
  required_linear_history         = true
  require_conversation_resolution = true
  lock_branch                     = false

  required_pull_request_reviews {
    required_approving_review_count = 0 # solo project — no reviewer requirement
    dismiss_stale_reviews           = true
  }
}

resource "github_branch_protection" "portfolio_system_dev" {
  repository_id = github_repository.portfolio_system.node_id
  pattern       = "dev"

  allows_force_pushes             = false
  allows_deletions                = false
  require_signed_commits          = true
  required_linear_history         = true
  require_conversation_resolution = true
  lock_branch                     = false

  depends_on = [github_branch.portfolio_system_dev]
}

# ── Branch protection — portfolio-content ─────────────────────────────────────
# Only the Railway builder service writes to main via the GitHub App runtime token.

resource "github_branch_protection" "portfolio_content_main" {
  repository_id = github_repository.portfolio_content.node_id
  pattern       = "main"

  allows_force_pushes             = false
  allows_deletions                = false
  require_signed_commits          = true
  required_linear_history         = true
  require_conversation_resolution = true
  lock_branch                     = false
}

# ── GitHub Actions secrets — portfolio-content ────────────────────────────────
# Bootstrap provisions REVALIDATE_SECRET only.
# PORTFOLIO_URL is provisioned by the platform module after the Vercel URL is known.
# This eliminates the placeholder → update → re-apply dance.

resource "github_actions_secret" "content_revalidate_secret" {
  repository  = github_repository.portfolio_content.name
  secret_name = "REVALIDATE_SECRET"
  value       = var.revalidate_secret
}

# ── CODEOWNERS — portfolio-system ─────────────────────────────────────────────
# CODEOWNERS is NOT managed by Terraform.
#
# Rationale: Terraform manages GitHub structure (repos, branches, protections,
# secrets). File content belongs in the repo itself, committed by the developer.
# Having Terraform commit CODEOWNERS via the GitHub Contents API creates a
# divergent remote commit that conflicts with the developer's first push.
#
# CODEOWNERS lives at .github/CODEOWNERS in the portfolio-system repo,
# committed as part of the initial code push.
