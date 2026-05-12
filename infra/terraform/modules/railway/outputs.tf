output "project_id" {
  description = "Railway project ID"
  value       = railway_project.portfolio.id
}

output "service_id" {
  description = "Railway builder service ID"
  value       = railway_service.builder.id
}

output "default_environment_id" {
  description = "ID of the auto-created production environment"
  value       = railway_project.portfolio.default_environment.id
}

output "builder_admin_url" {
  description = "URL to access the portfolio builder admin interface"
  value       = var.railway_custom_domain != "" ? "https://${var.railway_custom_domain}" : "https://railway.app/project/${railway_project.portfolio.id}"
}
