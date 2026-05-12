# Non-secret config for the bootstrap root module.
# Committed to git — contains NO secrets.
# Secrets are injected by Doppler as TF_VAR_* env vars via scripts/tf.sh.
#
# Apply with:
#   cd infra/terraform/bootstrap
#   make apply

github_owner = "imperialcoal"
