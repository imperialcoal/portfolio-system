#!/usr/bin/env sh
# =============================================================================
# scripts/tf.sh — Doppler → Terraform variable bridge
# =============================================================================
#
# Doppler enforces UPPER_CASE secret names.
# Terraform requires TF_VAR_lower_case env vars.
# This script bridges the two: maps Doppler names → TF_VAR_* and exec-s
# terraform, replacing this process entirely so no secrets linger.
#
# Usage (always via doppler run, always from the root module directory):
#   doppler run -- ../scripts/tf.sh <module> <terraform-command> [args...]
#
#   module: "bootstrap" | "platform"
#
# GitHub auth model: GitHub App (all layers)
#   - Terraform provider: App credentials (GITHUB_APP_*)
#   - Railway runtime:    App credentials injected as env vars → builder mints tokens
#   - Vercel page:        No auth needed (portfolio-content is public)
#
# Secret scoping — least privilege, conditional export per module:
#   bootstrap: GITHUB_APP_ID, GITHUB_APP_INSTALLATION_ID, GITHUB_APP_PEM_FILE,
#              REVALIDATE_SECRET
#   platform:  all bootstrap secrets + RAILWAY, VERCEL, ADMIN tokens
#
# Why exec instead of a subshell:
#   exec replaces this process image with terraform. Secrets set in this
#   script's environment are gone the moment exec fires.
# =============================================================================

MODULE="${1}"
shift

if [ -z "$MODULE" ]; then
	echo "❌ Usage: tf.sh <bootstrap|platform> <terraform-command> [args...]" >&2
	exit 1
fi

case "$MODULE" in
bootstrap | platform) ;;
*)
	echo "❌ Unknown module: '$MODULE'. Must be 'bootstrap' or 'platform'." >&2
	exit 1
	;;
esac

# ── Conditional export ────────────────────────────────────────────────────────
# Always required: bootstrap + platform (GitHub App auth + ISR webhook)
export TF_VAR_github_app_id="${GITHUB_APP_ID}"
export TF_VAR_github_app_installation_id="${GITHUB_APP_INSTALLATION_ID}"
export TF_VAR_github_app_pem_file="${GITHUB_APP_PEM_FILE}"
export TF_VAR_revalidate_secret="${REVALIDATE_SECRET}"

# Platform-only: Railway, Vercel, admin secret
# Note: GITHUB_PORTFOLIO_CONTENT_*_TOKEN removed — Railway now receives
# GitHub App credentials directly and mints installation tokens at runtime.
if [ "$MODULE" = "platform" ]; then
	export TF_VAR_railway_token="${RAILWAY_TERRAFORM_TOKEN}"
	export TF_VAR_vercel_token="${VERCEL_TERRAFORM_TOKEN}"
	export TF_VAR_admin_secret="${ADMIN_SECRET}"
fi

# ── Validation — fail fast ────────────────────────────────────────────────────
_missing=""

_require() {
	_var="$1"
	_source="$2"
	eval _val="\$$_var"
	if [ -z "$_val" ]; then
		_missing="${_missing}
    ${_var}  (Doppler: ${_source})"
	fi
}

# bootstrap + platform
_require TF_VAR_github_app_id "GITHUB_APP_ID"
_require TF_VAR_github_app_installation_id "GITHUB_APP_INSTALLATION_ID"
_require TF_VAR_github_app_pem_file "GITHUB_APP_PEM_FILE"
_require TF_VAR_revalidate_secret "REVALIDATE_SECRET"

# platform-only
if [ "$MODULE" = "platform" ]; then
	_require TF_VAR_railway_token "RAILWAY_TERRAFORM_TOKEN"
	_require TF_VAR_vercel_token "VERCEL_TERRAFORM_TOKEN"
	_require TF_VAR_admin_secret "ADMIN_SECRET"
fi

if [ -n "$_missing" ]; then
	echo "" >&2
	echo "❌ Missing required secrets from Doppler (module: ${MODULE}):" >&2
	printf "%s\n" "$_missing" >&2
	echo "" >&2
	echo "  Add them at:" >&2
	echo "  https://dashboard.doppler.com/workplace/projects/portfolio-system/configs/terraform" >&2
	echo "" >&2
	exit 1
fi

# ── Unset originals ───────────────────────────────────────────────────────────
unset GITHUB_APP_ID
unset GITHUB_APP_INSTALLATION_ID
unset GITHUB_APP_PEM_FILE
unset REVALIDATE_SECRET

if [ "$MODULE" = "platform" ]; then
	unset RAILWAY_TERRAFORM_TOKEN
	unset VERCEL_TERRAFORM_TOKEN
	unset ADMIN_SECRET
fi

# ── Hand off to terraform ─────────────────────────────────────────────────────
exec terraform "$@"
