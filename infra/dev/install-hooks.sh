#!/usr/bin/env bash
# infra/dev/install-hooks.sh
#
# Installs pre-commit hooks into the git checkout.
# Called by bootstrap.sh and devcontainer postCreateCommand.
# Safe to re-run — pre-commit install is idempotent.
#
# Usage:
#   ./infra/dev/install-hooks.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RESET='\033[0m'

ok() { echo -e "${GREEN}✓${RESET} $*"; }
warn() { echo -e "${YELLOW}⚠${RESET}  $*"; }

cd "${REPO_ROOT}"

if ! command -v pre-commit &>/dev/null; then
	warn "pre-commit not found — skipping hook install. Run: make setup"
	exit 0
fi

# Install the standard pre-commit hook (runs on git commit)
pre-commit install

# Install the pre-push hook (runs on git push) — catches heavier checks
pre-commit install --hook-type pre-push

ok "pre-commit hooks installed (commit + push)"

# Run a lightweight check to ensure hooks are working
# Only run if we're not in CI (avoids re-running on every postCreate in a container)
if [[ -z "${CI:-}" ]]; then
	echo "   Verifying hook configuration..."
	pre-commit validate-config 2>/dev/null && ok "Hook configuration valid" ||
		warn "Hook config validation failed — check .pre-commit-config.yaml"
fi
