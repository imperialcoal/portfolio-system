.PHONY: init plan apply output check-secrets

TF := doppler run -- ../scripts/tf.sh platform

init:
	$(TF) init

plan:
	$(TF) plan

apply:
	$(TF) apply

output:
	terraform output

# Verify Doppler holds all required platform secrets.
# Note: GITHUB_PORTFOLIO_CONTENT_*_TOKEN removed — Railway now receives
# GitHub App credentials and mints installation tokens at runtime.
check-secrets:
	@echo "── Presence check (exits non-zero if any secret is missing) ───"
	@doppler secrets get GITHUB_APP_ID --config terraform --plain > /dev/null \
		&& echo "  GITHUB_APP_ID              ✓" \
		|| echo "  GITHUB_APP_ID              ✗ MISSING"
	@doppler secrets get GITHUB_APP_INSTALLATION_ID --config terraform --plain > /dev/null \
		&& echo "  GITHUB_APP_INSTALLATION_ID ✓" \
		|| echo "  GITHUB_APP_INSTALLATION_ID ✗ MISSING"
	@doppler secrets get GITHUB_APP_PEM_FILE --config terraform --plain > /dev/null \
		&& echo "  GITHUB_APP_PEM_FILE        ✓" \
		|| echo "  GITHUB_APP_PEM_FILE        ✗ MISSING"
	@doppler secrets get REVALIDATE_SECRET --config terraform --plain > /dev/null \
		&& echo "  REVALIDATE_SECRET          ✓" \
		|| echo "  REVALIDATE_SECRET          ✗ MISSING"
	@doppler secrets get RAILWAY_TERRAFORM_TOKEN --config terraform --plain > /dev/null \
		&& echo "  RAILWAY_TERRAFORM_TOKEN    ✓" \
		|| echo "  RAILWAY_TERRAFORM_TOKEN    ✗ MISSING"
	@doppler secrets get VERCEL_TERRAFORM_TOKEN --config terraform --plain > /dev/null \
		&& echo "  VERCEL_TERRAFORM_TOKEN     ✓" \
		|| echo "  VERCEL_TERRAFORM_TOKEN     ✗ MISSING"
	@doppler secrets get ADMIN_SECRET --config terraform --plain > /dev/null \
		&& echo "  ADMIN_SECRET               ✓" \
		|| echo "  ADMIN_SECRET               ✗ MISSING"
	@echo ""
	@echo "── TF_VAR_* that tf.sh will set ───────────────────────────────"
	@echo "  TF_VAR_github_app_id              ← GITHUB_APP_ID"
	@echo "  TF_VAR_github_app_installation_id ← GITHUB_APP_INSTALLATION_ID"
	@echo "  TF_VAR_github_app_pem_file        ← GITHUB_APP_PEM_FILE"
	@echo "  TF_VAR_revalidate_secret          ← REVALIDATE_SECRET"
	@echo "  TF_VAR_railway_token              ← RAILWAY_TERRAFORM_TOKEN"
	@echo "  TF_VAR_vercel_token               ← VERCEL_TERRAFORM_TOKEN"
	@echo "  TF_VAR_admin_secret               ← ADMIN_SECRET"
