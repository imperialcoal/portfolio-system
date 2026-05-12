# Bootstrap outputs passed through for convenience
output "portfolio_system_repo_url" {
  description = "GitHub URL for the portfolio-system monorepo"
  value       = data.terraform_remote_state.bootstrap.outputs.portfolio_system_repo_url
}

output "portfolio_content_repo_url" {
  description = "GitHub URL for the portfolio-content Git CMS repo"
  value       = data.terraform_remote_state.bootstrap.outputs.portfolio_content_repo_url
}

# Platform outputs
output "builder_admin_url" {
  description = "URL to access the portfolio builder admin interface"
  value       = module.railway.builder_admin_url
}

output "portfolio_url" {
  description = "Public URL of the portfolio page"
  value       = module.vercel.portfolio_url
}

output "revalidate_webhook_endpoint" {
  description = "POST this from GitHub Actions in portfolio-content to trigger ISR"
  value       = module.vercel.revalidate_webhook_endpoint
}

output "railway_project_id" {
  value = module.railway.project_id
}

output "vercel_project_id" {
  value = module.vercel.project_id
}

output "post_apply_checklist" {
  description = "Steps to complete after platform apply"
  value       = <<-EOT

    ✅ Platform applied. Railway + Vercel provisioned.

    Deployed resources:
      Builder admin  → ${module.railway.builder_admin_url}
      Portfolio page → ${module.vercel.portfolio_url}
      ISR webhook    → ${module.vercel.revalidate_webhook_endpoint}

    GitHub Actions secrets on portfolio-content:
      REVALIDATE_SECRET ✓ (provisioned by bootstrap)
      PORTFOLIO_URL     ✓ (provisioned by platform)

    Post-apply checklist:

    1. Verify the builder is accessible at:
         ${module.railway.builder_admin_url}

    2. Verify the portfolio page is accessible at:
         ${module.vercel.portfolio_url}

    3. If vercel_portfolio_domain in platform.auto.tfvars is still a placeholder,
       update it to the real URL above then run:
         make apply
       This updates Railway env, Vercel env, AND the PORTFOLIO_URL Actions secret
       on portfolio-content — all in one apply. No bootstrap re-apply needed.

    4. Initialize portfolio content (first time only):
         curl -X POST ${module.railway.builder_admin_url}/api/portfolio/initialize \
           -b "admin_token=<your-admin-secret>"

  EOT
}
