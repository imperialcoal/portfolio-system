# Non-secret config for the platform root module.
# Committed to git — contains NO secrets.
# Secrets are injected by Doppler as TF_VAR_* env vars via scripts/tf.sh.
#
# Apply with:
#   cd infra/terraform/platform
#   make apply

github_owner            = "imperialcoal"
portfolio_system_branch = "main"
vercel_team_id          = ""

# Update after your first Vercel deploy to set the real subdomain.
# After updating, run make apply again to sync PORTFOLIO_URL on Railway.
# Also update bootstrap.auto.tfvars portfolio_url and re-run bootstrap make apply.
vercel_portfolio_domain = "placeholder.vercel.app"

# Set to your custom domain if you have one, otherwise leave empty.
railway_custom_domain = ""
