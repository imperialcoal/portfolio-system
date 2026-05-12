.PHONY: init plan apply output check-secrets destroy

# doppler run reads doppler.yaml in this directory and injects secrets as UPPER_CASE env vars.
# ../scripts/tf.sh maps them to TF_VAR_lower_case and exec-s terraform.
# bootstrap.auto.tfvars is loaded automatically by Terraform — no -var-file flag needed.

TF := doppler run -- ../scripts/tf.sh bootstrap

init:
	$(TF) init

plan:
	$(TF) plan

apply:
	$(TF) apply

output:
	terraform output

# Verify Doppler holds the required bootstrap secrets.
# Queries the Doppler API once per secret — avoids env stream corruption
# caused by GITHUB_APP_PEM_FILE's multi-line PEM value breaking grep.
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
	@echo ""
	@echo "── TF_VAR_* that tf.sh will set ───────────────────────────────"
	@echo "  TF_VAR_github_app_id              ← GITHUB_APP_ID"
	@echo "  TF_VAR_github_app_installation_id ← GITHUB_APP_INSTALLATION_ID"
	@echo "  TF_VAR_github_app_pem_file        ← GITHUB_APP_PEM_FILE"
	@echo "  TF_VAR_revalidate_secret          ← REVALIDATE_SECRET"

# Destroy is blocked by prevent_destroy = true on the GitHub repos.
# See docs/secrets/destroy-runbook.md before proceeding.
destroy:
	@echo "⚠️  GitHub repos have prevent_destroy = true."
	@echo "    See docs/secrets/destroy-runbook.md before proceeding."
	$(TF) destroy
