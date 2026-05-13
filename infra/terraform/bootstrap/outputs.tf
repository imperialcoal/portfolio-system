output "portfolio_system_repo_name" {
  value = module.github.portfolio_system_repo_name
}

output "portfolio_system_repo_url" {
  value = module.github.portfolio_system_repo_url
}

output "portfolio_system_git_clone_url" {
  description = "HTTPS clone URL for portfolio-system (read-only access; use SSH for push)"
  value       = module.github.portfolio_system_git_clone_url
}

output "portfolio_system_ssh_clone_url" {
  value = module.github.portfolio_system_ssh_clone_url
}

output "portfolio_system_default_branch" {
  value = module.github.portfolio_system_default_branch
}

output "portfolio_system_dev_branch" {
  value = module.github.portfolio_system_dev_branch
}

output "portfolio_content_repo_name" {
  description = "Consumed by platform via terraform_remote_state — do not remove"
  value       = module.github.portfolio_content_repo_name
}

output "portfolio_content_repo_url" {
  value = module.github.portfolio_content_repo_url
}

output "portfolio_content_git_clone_url" {
  value = module.github.portfolio_content_git_clone_url
}

output "portfolio_content_ssh_clone_url" {
  value = module.github.portfolio_content_ssh_clone_url
}

output "next_steps" {
  description = "Summary of provisioned resources and next steps"
  value       = <<-EOT

    ✅ Bootstrap applied.

    Repos:
      portfolio-system  → ${module.github.portfolio_system_repo_url}
      portfolio-content → ${module.github.portfolio_content_repo_url}

    SSH remote (portfolio-system):
      ${module.github.portfolio_system_ssh_clone_url}

    Push your code (first time only):
      git remote remove origin 2>/dev/null || true
      git remote add origin ${module.github.portfolio_system_ssh_clone_url}
      git push -u origin main
      # No --force needed. The repo is empty (auto_init = false).
      # Your push becomes the repo's first commit — clean fast-forward.

    Full workflow → infra/terraform/README.md
    Note: dev branch is created automatically by platform apply.

    Next: install Railway + Vercel GitHub Apps, then apply platform.

  EOT
}
