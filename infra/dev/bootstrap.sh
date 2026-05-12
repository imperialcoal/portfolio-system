#!/usr/bin/env bash
#
# Idempotent developer environment setup for Ubuntu / WSL2.
# Safe to re-run on an existing machine — every step checks before acting.
#
# Usage:
#   make setup          (recommended)
#   ./infra/dev/bootstrap.sh  (direct)
#
# What this does NOT do:
#   - Modify your shell RC files (add to PATH etc.) — instructions are printed
#   - Authenticate to Doppler / GitHub — instructions are printed
#   - Destroy or downgrade anything silently
#
# Supported: Ubuntu 22.04 LTS, Ubuntu 24.04 LTS, WSL2
# Not supported: macOS, other Linux distros (use the devcontainer instead)

set -euo pipefail

# ── Resolve repo root and load version pins ───────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
VERSIONS_ENV="${SCRIPT_DIR}/versions.env"

if [[ ! -f "${VERSIONS_ENV}" ]]; then
	echo "✗ versions.env not found at ${VERSIONS_ENV}" >&2
	exit 1
fi

# shellcheck source=versions.env
source "${VERSIONS_ENV}"

# ── Colour helpers ────────────────────────────────────────────────────────────
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
RESET='\033[0m'

ok() { echo -e "${GREEN}✓${RESET} $*"; }
warn() { echo -e "${YELLOW}⚠${RESET}  $*"; }
err() { echo -e "${RED}✗${RESET} $*"; }
step() { echo -e "\n${BOLD}── $* ──────────────────────────────────────────────────${RESET}"; }

# ── Prerequisite: running on Ubuntu ──────────────────────────────────────────
if ! grep -qi "ubuntu" /etc/os-release 2>/dev/null; then
	err "This script requires Ubuntu (WSL2 or native)."
	echo "   For other OS, open the devcontainer: code --folder-uri vscode-remote://..."
	exit 1
fi

# ── Helper: version_gte a b → true if a >= b ─────────────────────────────────
version_gte() {
	# Use awk instead of head -n1 to avoid SIGPIPE under set -o pipefail
	[ "$(printf '%s\n' "$1" "$2" | sort -V | awk 'NR==1')" = "$2" ]
}

echo ""
echo -e "${BOLD}portfolio-system — dev environment bootstrap${RESET}"
echo "Versions sourced from: infra/dev/versions.env"
echo ""

# ─────────────────────────────────────────────────────────────────────────────
step "System packages"
# ─────────────────────────────────────────────────────────────────────────────

sudo apt-get update -qq
sudo apt-get install -y --no-install-recommends \
	curl \
	git \
	build-essential \
	ca-certificates \
	gnupg \
	lsb-release \
	unzip \
	wget \
	jq \
	pipx \
	2>/dev/null

ok "System packages present"

# ─────────────────────────────────────────────────────────────────────────────
step "Go ${GO_VERSION}"
# ─────────────────────────────────────────────────────────────────────────────

INSTALLED_GO=""
if command -v go &>/dev/null; then
	INSTALLED_GO="$(go version | awk '{print $3}' | sed 's/go//')"
fi

if [[ -n "${INSTALLED_GO}" ]] && version_gte "${INSTALLED_GO}" "${GO_VERSION}"; then
	ok "Go ${INSTALLED_GO} already installed"
else
	warn "Installing Go ${GO_VERSION}..."
	GO_ARCHIVE="go${GO_VERSION}.linux-amd64.tar.gz"
	curl -fsSL "https://go.dev/dl/${GO_ARCHIVE}" -o "/tmp/${GO_ARCHIVE}"
	sudo rm -rf /usr/local/go
	sudo tar -C /usr/local -xzf "/tmp/${GO_ARCHIVE}"
	rm "/tmp/${GO_ARCHIVE}"
	ok "Go ${GO_VERSION} installed to /usr/local/go"

	# Ensure PATH contains go — print instruction if not already present
	if ! echo "${PATH}" | grep -q "/usr/local/go/bin"; then
		warn "Add the following to your ~/.bashrc or ~/.zshrc if not already present:"
		echo '   export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin'
		echo "   Then run: source ~/.bashrc"
	fi
fi

# ─────────────────────────────────────────────────────────────────────────────
step "Node.js ${NODE_VERSION}"
# ─────────────────────────────────────────────────────────────────────────────

INSTALLED_NODE=""
if command -v node &>/dev/null; then
	INSTALLED_NODE="$(node --version | sed 's/v//' | cut -d. -f1)"
fi

if [[ "${INSTALLED_NODE}" == "${NODE_VERSION}" ]]; then
	ok "Node.js v${NODE_VERSION} already installed"
else
	warn "Installing Node.js ${NODE_VERSION} via NodeSource..."
	curl -fsSL "https://deb.nodesource.com/setup_${NODE_VERSION}.x" | sudo -E bash - 2>/dev/null
	sudo apt-get install -y nodejs 2>/dev/null
	ok "Node.js $(node --version) installed"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "pnpm ${PNPM_VERSION}"
# ─────────────────────────────────────────────────────────────────────────────

INSTALLED_PNPM_MAJOR=""
if command -v pnpm &>/dev/null; then
	INSTALLED_PNPM_MAJOR="$(pnpm --version | cut -d. -f1)"
fi

if [[ "${INSTALLED_PNPM_MAJOR}" == "${PNPM_MAJOR}" ]]; then
	ok "pnpm $(pnpm --version) already installed (major ${PNPM_MAJOR}.x ✓)"
else
	warn "Installing pnpm ${PNPM_VERSION}..."
	# --force allows npm to install even when a different version is already global
	npm install -g "pnpm@${PNPM_VERSION}" --force --silent
	ok "pnpm $(pnpm --version) installed"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "Python ${PYTHON_VERSION} + pipx"
# ─────────────────────────────────────────────────────────────────────────────

if command -v python3 &>/dev/null; then
	PY_VER="$(python3 --version | awk '{print $2}')"
	ok "Python ${PY_VER} available"
else
	warn "Python not found — installing python${PYTHON_VERSION}..."
	sudo apt-get install -y "python${PYTHON_VERSION}" "python${PYTHON_VERSION}-venv" 2>/dev/null
fi

# pipx is installed via apt in the system packages step above.
# If it's still missing here something went wrong with apt — surface it clearly.
if ! command -v pipx &>/dev/null; then
	err "pipx not found after apt install — try: sudo apt-get install -y pipx"
	exit 1
fi
# Ensure pipx bin dir is on PATH (idempotent)
pipx ensurepath --force >/dev/null 2>&1 || true
ok "pipx available"

# ─────────────────────────────────────────────────────────────────────────────
step "pre-commit ${PRECOMMIT_VERSION}"
# ─────────────────────────────────────────────────────────────────────────────

INSTALLED_PC=""
if command -v pre-commit &>/dev/null; then
	INSTALLED_PC="$(pre-commit --version | awk '{print $2}')"
fi

if [[ "${INSTALLED_PC}" == "${PRECOMMIT_VERSION}" ]]; then
	ok "pre-commit ${PRECOMMIT_VERSION} already installed"
else
	warn "Installing pre-commit ${PRECOMMIT_VERSION} via pipx..."
	pipx install "pre-commit==${PRECOMMIT_VERSION}" --force --quiet
	ok "pre-commit $(pre-commit --version | awk '{print $2}') installed"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "Terraform ${TERRAFORM_VERSION}"
# ─────────────────────────────────────────────────────────────────────────────

INSTALLED_TF=""
if command -v terraform &>/dev/null; then
	INSTALLED_TF="$(terraform version -json 2>/dev/null | jq -r '.terraform_version' 2>/dev/null || terraform version 2>&1 | awk 'NR==1{print $2}' | sed 's/v//')"
fi

if [[ "${INSTALLED_TF}" == "${TERRAFORM_VERSION}" ]]; then
	ok "Terraform ${TERRAFORM_VERSION} already installed"
else
	warn "Installing Terraform ${TERRAFORM_VERSION}..."
	TF_ZIP="terraform_${TERRAFORM_VERSION}_linux_amd64.zip"
	curl -fsSL "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/${TF_ZIP}" -o "/tmp/${TF_ZIP}"
	sudo unzip -o "/tmp/${TF_ZIP}" -d /usr/local/bin/ >/dev/null
	rm "/tmp/${TF_ZIP}"
	ok "Terraform $(terraform version 2>&1 | awk 'NR==1{print $2}') installed"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "tflint ${TFLINT_VERSION}"
# ─────────────────────────────────────────────────────────────────────────────

INSTALLED_TFLINT=""
if command -v tflint &>/dev/null; then
	INSTALLED_TFLINT="$(tflint --version 2>&1 | awk 'NR==1{print $3}' | sed 's/v//')"
fi

if [[ "${INSTALLED_TFLINT}" == "${TFLINT_VERSION}" ]]; then
	ok "tflint ${TFLINT_VERSION} already installed"
else
	warn "Installing tflint ${TFLINT_VERSION}..."
	TFLINT_ZIP="tflint_linux_amd64.zip"
	curl -fsSL "https://github.com/terraform-linters/tflint/releases/download/v${TFLINT_VERSION}/${TFLINT_ZIP}" \
		-o "/tmp/${TFLINT_ZIP}"
	sudo unzip -o "/tmp/${TFLINT_ZIP}" -d /usr/local/bin/ >/dev/null
	rm "/tmp/${TFLINT_ZIP}"
	ok "tflint $(tflint --version 2>&1 | awk 'NR==1{print $3}') installed"
fi

# Initialize tflint plugins (built-in terraform ruleset).
# Runs once here so make lint and CI don't need network access at lint time.
# Must run from infra/terraform/ where .tflint.hcl lives.
if [[ -d "${REPO_ROOT}/infra/terraform" ]]; then
	(cd "${REPO_ROOT}/infra/terraform" && tflint --init 2>/dev/null && ok "tflint plugins initialized") || warn "tflint --init failed — lint may require network access on first run"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "Doppler CLI"
# ─────────────────────────────────────────────────────────────────────────────

if command -v doppler &>/dev/null; then
	ok "Doppler CLI $(doppler --version 2>&1 | awk 'NR==1') already installed"
else
	warn "Installing Doppler CLI..."
	curl -sLf --retry 3 --tlsv1.2 --proto '=https' \
		'https://packages.doppler.com/public/cli/gpg.DE2A7741A397C129.key' |
		sudo gpg --dearmor -o /usr/share/keyrings/doppler-archive-keyring.gpg
	echo "deb [signed-by=/usr/share/keyrings/doppler-archive-keyring.gpg] \
    https://packages.doppler.com/public/cli/deb/debian any-version main" |
		sudo tee /etc/apt/sources.list.d/doppler-cli.list >/dev/null
	sudo apt-get update -qq && sudo apt-get install -y doppler 2>/dev/null
	ok "Doppler CLI $(doppler --version 2>&1 | awk 'NR==1') installed"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "GitHub CLI"
# ─────────────────────────────────────────────────────────────────────────────

if command -v gh &>/dev/null; then
	ok "GitHub CLI $(gh --version 2>&1 | awk 'NR==1{print $3}') already installed"
else
	warn "Installing GitHub CLI..."
	curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg |
		sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg 2>/dev/null
	echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] \
    https://cli.github.com/packages stable main" |
		sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
	sudo apt-get update -qq && sudo apt-get install -y gh 2>/dev/null
	ok "GitHub CLI $(gh --version 2>&1 | awk 'NR==1{print $3}') installed"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "Docker (availability check)"
# ─────────────────────────────────────────────────────────────────────────────

if command -v docker &>/dev/null; then
	ok "Docker $(docker --version | awk '{print $3}' | tr -d ',') available"
else
	warn "Docker not found — builder smoke tests and devcontainer require it"
	echo "   Install Docker Desktop (Windows/WSL2): https://docs.docker.com/desktop/wsl/"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "Pre-commit hooks"
# ─────────────────────────────────────────────────────────────────────────────

"${SCRIPT_DIR}/install-hooks.sh"

# ─────────────────────────────────────────────────────────────────────────────
step "JS dependencies (pnpm install)"
# ─────────────────────────────────────────────────────────────────────────────

cd "${REPO_ROOT}"
# --frozen-lockfile is intentionally omitted here.
# This is setup, not CI — we want pnpm to update the lockfile if the
# pnpm version changed. CI uses --frozen-lockfile in .github/workflows/ci.yml.
pnpm install --silent
ok "pnpm dependencies installed"

# ─────────────────────────────────────────────────────────────────────────────
step "Go dependencies (go mod download)"
# ─────────────────────────────────────────────────────────────────────────────

cd "${REPO_ROOT}/builder"
go mod download
go mod tidy
ok "Go dependencies downloaded and go.sum verified"
cd "${REPO_ROOT}"

# ─────────────────────────────────────────────────────────────────────────────
step "Doppler authentication check"
# ─────────────────────────────────────────────────────────────────────────────

if doppler whoami &>/dev/null; then
	DOPPLER_EMAIL="$(doppler whoami 2>/dev/null | jq -r '.email // empty' 2>/dev/null || true)"
	ok "Doppler authenticated${DOPPLER_EMAIL:+ as ${DOPPLER_EMAIL}}"
else
	warn "Doppler not authenticated — run the following to log in:"
	echo ""
	echo "   doppler login"
	echo "   doppler setup --project portfolio-system --config dev"
	echo ""
fi

# ─────────────────────────────────────────────────────────────────────────────
step "HTMX static asset"
# ─────────────────────────────────────────────────────────────────────────────

HTMX_PATH="${REPO_ROOT}/builder/static/htmx.min.js"
if [[ -f "${HTMX_PATH}" ]] && [[ -s "${HTMX_PATH}" ]]; then
	ok "HTMX ${HTMX_VERSION} already present at builder/static/htmx.min.js"
else
	warn "Fetching HTMX ${HTMX_VERSION}..."
	curl -fsSL "https://unpkg.com/htmx.org@${HTMX_VERSION}/dist/htmx.min.js" \
		-o "${HTMX_PATH}"
	ok "HTMX ${HTMX_VERSION} saved to builder/static/htmx.min.js"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "Secrets baseline"
# ─────────────────────────────────────────────────────────────────────────────

BASELINE="${REPO_ROOT}/.secrets.baseline"
if [[ -f "${BASELINE}" ]]; then
	ok "detect-secrets baseline already exists (.secrets.baseline)"
else
	warn "Generating .secrets.baseline (required for detect-secrets pre-commit hook)..."
	detect-secrets scan \
		--exclude-files '\.github/test-fixtures/dummy-app\.pem' \
		--exclude-files '.*\.env\.example' \
		>"${BASELINE}"
	ok ".secrets.baseline generated — commit this file with your first push"
fi

# ─────────────────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}Running environment doctor...${RESET}"
echo ""
"${SCRIPT_DIR}/doctor.sh"
