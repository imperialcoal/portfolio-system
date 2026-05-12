# modules/shared/locals.tf
#
# Common normalization and validation conventions shared across modules.
#
# Usage in other modules:
#   module "shared" {
#     source        = "../shared"
#     portfolio_url = var.portfolio_url
#     github_owner  = var.github_owner
#   }
#
# Then reference: module.shared.portfolio_url_normalized

locals {
  # Strip trailing slash from URLs so downstream consumers don't have to
  # guard against "https://example.com/" vs "https://example.com".
  portfolio_url_normalized = trimsuffix(var.portfolio_url, "/")

  # Lowercase and trim github_owner to prevent subtle mismatches in
  # resource names, API calls, and remote state path references.
  github_owner_normalized = lower(trimspace(var.github_owner))

  # Standard content repo branch — single source of truth so if you ever
  # rename it, it changes in one place.
  content_repo_branch = "main"

  # Canonical resource name prefix used across Railway, Vercel, and GitHub.
  # Keeping this consistent ensures all provisioned resources are identifiable
  # as belonging to the same project.
  project_name = "portfolio"
}
