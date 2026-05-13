output "portfolio_system_repo_name" {
  value = github_repository.portfolio_system.name
}

output "portfolio_system_repo_url" {
  value = github_repository.portfolio_system.html_url
}

output "portfolio_system_git_clone_url" {
  description = "HTTPS clone URL for portfolio-system"
  value       = github_repository.portfolio_system.http_clone_url
}

output "portfolio_system_ssh_clone_url" {
  description = "SSH clone URL for portfolio-system"
  value       = github_repository.portfolio_system.ssh_clone_url
}

output "portfolio_system_default_branch" {
  # default_branch attribute is deprecated in provider 6.x.
  # The default branch is always "main" — set by auto_init and enforced by branch protection.
  value = "main"
}

output "portfolio_system_dev_branch" {
  # dev branch is created by the developer after first push, not by Terraform.
  # Hardcoded to "dev" — the branch name is fixed by convention.
  value = "dev"
}

output "portfolio_content_repo_name" {
  description = "Bare repo name — consumed by platform via terraform_remote_state"
  value       = github_repository.portfolio_content.name
}

output "portfolio_content_repo_url" {
  value = github_repository.portfolio_content.html_url
}

output "portfolio_content_git_clone_url" {
  description = "HTTPS clone URL for portfolio-content"
  value       = github_repository.portfolio_content.http_clone_url
}

output "portfolio_content_ssh_clone_url" {
  description = "SSH clone URL for portfolio-content"
  value       = github_repository.portfolio_content.ssh_clone_url
}
