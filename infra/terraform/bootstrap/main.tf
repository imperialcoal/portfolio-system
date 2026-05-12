module "shared" {
  source = "../modules/shared"

  # bootstrap does not need portfolio_url — platform owns the Vercel URL.
  # Pass a placeholder to satisfy the shared module's required variable.
  # The shared module only normalizes it; bootstrap never uses the output.
  portfolio_url = "https://placeholder.vercel.app"
  github_owner  = var.github_owner
}

module "github" {
  source = "../modules/github"

  github_owner      = module.shared.github_owner_normalized
  revalidate_secret = var.revalidate_secret
}
