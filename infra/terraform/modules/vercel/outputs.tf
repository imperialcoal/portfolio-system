output "project_id" {
  description = "Vercel project ID"
  value       = vercel_project.portfolio.id
}

output "portfolio_url" {
  description = "Public portfolio URL"
  value       = "https://${vercel_project.portfolio.name}.vercel.app"
}

output "revalidate_webhook_endpoint" {
  description = "ISR revalidate endpoint — called by GitHub Actions in portfolio-content on push"
  value       = "https://${vercel_project.portfolio.name}.vercel.app/api/revalidate"
}
