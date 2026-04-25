output "portfolio_system_repo_url" {
  description = "GitHub URL for the portfolio-system monorepo"
  value       = github_repository.portfolio_system.html_url
}

output "portfolio_content_repo_url" {
  description = "GitHub URL for the portfolio-content Git CMS repo"
  value       = github_repository.portfolio_content.html_url
}

output "railway_builder_url" {
  description = "Railway URL for the Go+HTMX builder service"
  value       = "https://${var.railway_service_domain}"
}

output "vercel_portfolio_url" {
  description = "Vercel deployment URL for the public portfolio"
  value       = "https://${var.vercel_portfolio_domain}"
}
