#!/usr/bin/env bash
#
# Read-only environment health check. Prints the status of every required tool.
# Never installs anything — run `make setup` to fix problems.
#
# Usage:
#   make doctor
#   ./infra/dev/doctor.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
VERSIONS_ENV="${SCRIPT_DIR}/versions.env"

# shellcheck source=versions.env
source "${VERSIONS_ENV}"

# ── Colour helpers ────────────────────────────────────────────────────────────
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
RESET='\033[0m'

PASS=0
WARN=0
FAIL=0

check_ok() {
	echo -e "${GREEN}✓${RESET}  $*"
	((PASS++)) || true
}
check_warn() {
	echo -e "${YELLOW}⚠${RESET}  $*"
	((WARN++)) || true
}
check_fail() {
	echo -e "${RED}✗${RESET}  $*"
	((FAIL++)) || true
}

# ── Helper: compare versions ──────────────────────────────────────────────────
version_gte() {
	# Use awk instead of head -n1 to avoid SIGPIPE under set -o pipefail
	[ "$(printf '%s\n' "$1" "$2" | sort -V | awk 'NR==1')" = "$2" ]
}

version_eq() {
	[[ "$1" == "$2" ]]
}

echo ""
echo -e "${BOLD}portfolio-system — environment doctor${RESET}"
echo "Expected versions from: infra/dev/versions.env"
echo ""

# ── Go ────────────────────────────────────────────────────────────────────────
if command -v go &>/dev/null; then
	GOV="$(go version | awk '{print $3}' | sed 's/go//')"
	if version_gte "${GOV}" "${GO_VERSION}"; then
		check_ok "Go              ${GOV}  (need ≥ ${GO_VERSION})"
	else
		check_fail "Go              ${GOV}  (need ≥ ${GO_VERSION}) — run: make setup"
	fi
else
	check_fail "Go              not found  (need ${GO_VERSION}) — run: make setup"
fi

# ── Node.js ───────────────────────────────────────────────────────────────────
if command -v node &>/dev/null; then
	NODEV="$(node --version | sed 's/v//' | cut -d. -f1)"
	if [[ "${NODEV}" == "${NODE_VERSION}" ]]; then
		check_ok "Node.js         v$(node --version | sed 's/v//')  (need ${NODE_VERSION}.x)"
	else
		check_fail "Node.js         v${NODEV}.x  (need ${NODE_VERSION}.x) — run: make setup"
	fi
else
	check_fail "Node.js         not found  (need ${NODE_VERSION}.x) — run: make setup"
fi

# ── pnpm ──────────────────────────────────────────────────────────────────────
if command -v pnpm &>/dev/null; then
	PNPMV="$(pnpm --version)"
	PNPM_MAJOR="$(echo "${PNPMV}" | cut -d. -f1)"
	EXPECTED_MAJOR="$(echo "${PNPM_VERSION}" | cut -d. -f1)"
	if [[ "${PNPM_MAJOR}" == "${EXPECTED_MAJOR}" ]]; then
		check_ok "pnpm            ${PNPMV}  (need major ${EXPECTED_MAJOR}.x)"
	else
		check_fail "pnpm            ${PNPMV}  (need major ${EXPECTED_MAJOR}.x) — run: make setup"
	fi
else
	check_fail "pnpm            not found  (need ${PNPM_VERSION}) — run: make setup"
fi

# ── Python ────────────────────────────────────────────────────────────────────
if command -v python3 &>/dev/null; then
	PYV="$(python3 --version | awk '{print $2}')"
	check_ok "Python          ${PYV}"
else
	check_warn "Python          not found  (optional for native, required in container)"
fi

# ── pre-commit ────────────────────────────────────────────────────────────────
if command -v pre-commit &>/dev/null; then
	PCV="$(pre-commit --version | awk '{print $2}')"
	if version_gte "${PCV}" "${PRECOMMIT_VERSION}"; then
		check_ok "pre-commit      ${PCV}  (need ≥ ${PRECOMMIT_VERSION})"
	else
		check_warn "pre-commit      ${PCV}  (need ≥ ${PRECOMMIT_VERSION}) — run: make setup"
	fi
else
	check_fail "pre-commit      not found  (need ${PRECOMMIT_VERSION}) — run: make setup"
fi

# ── Git hooks installed ───────────────────────────────────────────────────────
HOOKS_DIR="${REPO_ROOT}/.git/hooks"
if [[ -f "${HOOKS_DIR}/pre-commit" ]] && grep -q "pre-commit" "${HOOKS_DIR}/pre-commit" 2>/dev/null; then
	check_ok "Git hooks       installed (pre-commit managed)"
else
	check_warn "Git hooks       not installed — run: make setup"
fi

# ── Terraform ─────────────────────────────────────────────────────────────────
if command -v terraform &>/dev/null; then
	TFV="$(terraform version -json 2>/dev/null | jq -r '.terraform_version' 2>/dev/null ||
		terraform version 2>&1 | awk 'NR==1{print $2}' | sed 's/v//')"
	if version_eq "${TFV}" "${TERRAFORM_VERSION}"; then
		check_ok "Terraform       ${TFV}  (need = ${TERRAFORM_VERSION})"
	else
		check_warn "Terraform       ${TFV}  (need = ${TERRAFORM_VERSION}) — exact pin required"
	fi
else
	check_fail "Terraform       not found  (need ${TERRAFORM_VERSION}) — run: make setup"
fi

# ── tflint ────────────────────────────────────────────────────────────────────
if command -v tflint &>/dev/null; then
	TFLV="$(tflint --version 2>&1 | awk 'NR==1{print $3}' | sed 's/v//')"
	if version_eq "${TFLV}" "${TFLINT_VERSION}"; then
		check_ok "tflint          ${TFLV}  (need = ${TFLINT_VERSION})"
	else
		check_warn "tflint          ${TFLV}  (need = ${TFLINT_VERSION}) — run: make setup"
	fi
else
	check_fail "tflint          not found  (need ${TFLINT_VERSION}) — run: make setup"
fi

# ── Doppler CLI ───────────────────────────────────────────────────────────────
if command -v doppler &>/dev/null; then
	DOPPV="$(doppler --version 2>&1 | awk 'NR==1{print $NF}')"
	check_ok "Doppler CLI     ${DOPPV}"
else
	check_fail "Doppler CLI     not found — run: make setup"
fi

# ── Doppler auth ──────────────────────────────────────────────────────────────
if command -v doppler &>/dev/null; then
	if doppler whoami &>/dev/null 2>&1; then
		DOPPLER_EMAIL="$(doppler whoami 2>/dev/null | jq -r '.email // empty' 2>/dev/null || true)"
		check_ok "Doppler auth    ${DOPPLER_EMAIL:-authenticated}"
	else
		check_warn "Doppler auth    not authenticated — run: doppler login"
	fi
fi

# ── GitHub CLI ────────────────────────────────────────────────────────────────
if command -v gh &>/dev/null; then
	GHV="$(gh --version 2>&1 | awk 'NR==1{print $3}')"
	check_ok "GitHub CLI      ${GHV}"
else
	check_warn "GitHub CLI      not found — run: make setup"
fi

# ── Docker ────────────────────────────────────────────────────────────────────
if command -v docker &>/dev/null && docker info &>/dev/null 2>&1; then
	DOCKV="$(docker --version | awk '{print $3}' | tr -d ',')"
	check_ok "Docker          ${DOCKV}  (daemon running)"
elif command -v docker &>/dev/null; then
	check_warn "Docker          installed but daemon not running"
else
	check_warn "Docker          not found  (needed for builder smoke test + devcontainer)"
fi

# ── HTMX asset ───────────────────────────────────────────────────────────────
HTMX_PATH="${REPO_ROOT}/builder/static/htmx.min.js"
if [[ -f "${HTMX_PATH}" ]] && [[ -s "${HTMX_PATH}" ]]; then
	check_ok "HTMX asset      builder/static/htmx.min.js present"
else
	check_warn "HTMX asset      builder/static/htmx.min.js missing — run: make setup"
fi

# ── JS deps ───────────────────────────────────────────────────────────────────
if [[ -d "${REPO_ROOT}/node_modules" ]]; then
	check_ok "JS deps         node_modules present"
else
	check_warn "JS deps         node_modules missing — run: make setup"
fi

# ── Summary ───────────────────────────────────────────────────────────────────
echo ""
echo "────────────────────────────────────────────────────────────────"
echo -e "${GREEN}✓ ${PASS} passed${RESET}   ${YELLOW}⚠ ${WARN} warnings${RESET}   ${RED}✗ ${FAIL} failed${RESET}"
echo ""

if [[ ${FAIL} -gt 0 ]]; then
	echo -e "  Run ${BOLD}make setup${RESET} to fix failures."
	echo ""
	exit 1
fi

if [[ ${WARN} -gt 0 ]]; then
	echo -e "  Warnings are non-blocking but should be addressed."
	echo ""
	# Warnings are non-fatal — exit 0 so CI doesn't fail on optional tools
fi
