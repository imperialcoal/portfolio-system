output "portfolio_url_normalized" {
  description = "portfolio_url with trailing slash stripped"
  value       = local.portfolio_url_normalized
}

output "github_owner_normalized" {
  description = "github_owner lowercased and trimmed"
  value       = local.github_owner_normalized
}

output "content_repo_branch" {
  description = "Canonical content repo branch name"
  value       = local.content_repo_branch
}

output "project_name" {
  description = "Canonical project name prefix used across all provisioned resources"
  value       = local.project_name
}
