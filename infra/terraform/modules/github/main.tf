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

  #checkov:skip=CKV_GIT_1: Intentionally public — this is a portfolio showcase repo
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

  #checkov:skip=CKV_GIT_1: Intentionally public — portfolio content is a public Git CMS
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
# The dev branch is NOT managed by Terraform.
#
# Rationale: portfolio-system uses auto_init = false (empty repo). Terraform
# cannot create a branch before the developer's first push — there is no source
# commit to branch from. This is a sequencing constraint of empty repo bootstrapping.
#
# After your first push to main, run once:
#   git checkout -b dev && git push -u origin dev && git checkout main
#
# Terraform manages branch protection on the dev pattern (below), which applies
# automatically when the branch is created — no re-apply needed.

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

  #checkov:skip=CKV_GIT_5: Solo project — 0 required reviewers is intentional
  required_pull_request_reviews {
    required_approving_review_count = 0 # solo project — no reviewer requirement
    dismiss_stale_reviews           = true
  }
}

# github_branch_protection "portfolio_system_dev" intentionally not here.
# Dev branch and its protection are both managed in platform/main.tf.
# They live together in platform because platform runs after the first push —
# the sequencing dependency that makes dev branch creation possible.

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
