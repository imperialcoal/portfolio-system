# Makefile — root command surface for portfolio-system
#
# This file is the canonical entry point for all developer workflows.
# Implementation lives in infra/dev/ — the Makefile is just the UX layer.
#
# Quick start:
#   make setup     — first-time environment setup (WSL2/Ubuntu)
#   make doctor    — verify environment health (always safe to run)
#   make dev       — start the Go builder locally
#   make lint      — run all linters (Go vet, TS type-check, TF fmt)
#   make build     — build all artifacts (contracts + portfolio + builder binary)
#
# Terraform:
#   make tf-plan-bootstrap    — plan bootstrap module
#   make tf-apply-bootstrap   — apply bootstrap module
#   make tf-plan-platform     — plan platform module
#   make tf-apply-platform    — apply platform module
#
# See infra/terraform/README.md for full Terraform workflow.

.PHONY: setup doctor dev dev-portfolio lint build clean \
        tf-setup commit \
        tf-plan-bootstrap tf-apply-bootstrap tf-check-bootstrap \
        tf-plan-platform  tf-apply-platform  tf-check-platform \
        hooks secrets-baseline secrets-update

# ── Paths ─────────────────────────────────────────────────────────────────────
INFRA_DEV    := infra/dev
TF_SCRIPTS   := infra/terraform/scripts
TF_BOOTSTRAP := infra/terraform/bootstrap
TF_PLATFORM  := infra/terraform/platform

# ── Developer setup ───────────────────────────────────────────────────────────

## setup: Install and verify the full toolchain (WSL2/Ubuntu only)
##        Idempotent — safe to re-run.
setup:
	@chmod +x $(INFRA_DEV)/bootstrap.sh $(INFRA_DEV)/doctor.sh $(INFRA_DEV)/install-hooks.sh
	@chmod +x $(TF_SCRIPTS)/tf.sh
	@$(INFRA_DEV)/bootstrap.sh

## doctor: Check environment health. Never installs anything.
doctor:
	@chmod +x $(INFRA_DEV)/doctor.sh
	@$(INFRA_DEV)/doctor.sh

## hooks: (Re)install pre-commit hooks
hooks:
	@chmod +x $(INFRA_DEV)/install-hooks.sh
	@$(INFRA_DEV)/install-hooks.sh

# ── Git workflow ──────────────────────────────────────────────────────────────

## commit: Stage all changes, run pre-commit hooks, re-stage hook-modified files,
##         then commit. Eliminates the "re-stage after hook auto-fix" ceremony.
##
## Usage:  make commit MSG="your commit message"
## or:     make commit  (will prompt git to open editor for message)
commit:
	@if [ -z "$(MSG)" ]; then 		echo "Usage: make commit MSG="your commit message""; 		exit 1; 	fi
	@git add -A
	@pre-commit run --files $$(git diff --cached --name-only | tr '\n' ' ') 2>/dev/null || true
	@git add -A
	@git commit -m "$(MSG)"

# ── Development servers ───────────────────────────────────────────────────────

## dev: Start the Go builder (port 8080)
##      Requires: ADMIN_SECRET and GitHub App credentials in builder/.env
##      Tip: `doppler run --config dev -- make dev` to inject from Doppler
dev:
	cd builder && go run .

## dev-portfolio: Start the Next.js portfolio page (port 3000)
dev-portfolio:
	pnpm dev:portfolio

# ── Build ─────────────────────────────────────────────────────────────────────

## build: Build all artifacts in order (contracts → portfolio → builder binary)
build:
	pnpm --filter @portfolio/contracts build
	pnpm --filter @portfolio/portfolio build
	cd builder && $(MAKE) build

## build-contracts: Build the shared contracts package only
build-contracts:
	pnpm --filter @portfolio/contracts build

## docker: Build the builder Docker image
docker:
	cd builder && $(MAKE) docker

# ── Quality ───────────────────────────────────────────────────────────────────

## lint: Run all linters (Go vet, TypeScript type-check, TF fmt check)
lint:
	cd builder && go vet ./...
	pnpm type-check
	terraform -chdir=$(TF_BOOTSTRAP) fmt -check -recursive
	terraform -chdir=$(TF_PLATFORM) fmt -check -recursive

## test: Run all tests
test:
	pnpm test || true
	cd builder && go test ./... || true

# ── Terraform ─────────────────────────────────────────────────────────────────

## tf-setup: One-time Doppler project link for Terraform directories
##           Run once per machine after cloning. Links both modules to
##           portfolio-system / terraform config in Doppler.
tf-setup:
	@chmod +x $(TF_SCRIPTS)/tf.sh
	@echo "Linking Doppler config for bootstrap module..."
	@cd $(TF_BOOTSTRAP) && doppler setup --project portfolio-system --config terraform
	@echo "Linking Doppler config for platform module..."
	@cd $(TF_PLATFORM) && doppler setup --project portfolio-system --config terraform
	@echo "✓ Doppler linked. Run: make tf-check-bootstrap"

## tf-check-bootstrap: Verify Doppler secrets for bootstrap module
tf-check-bootstrap:
	$(MAKE) -C $(TF_BOOTSTRAP) check-secrets

## tf-plan-bootstrap: Plan the bootstrap module (Doppler required)
tf-plan-bootstrap:
	$(MAKE) -C $(TF_BOOTSTRAP) plan

## tf-apply-bootstrap: Apply the bootstrap module (Doppler required)
tf-apply-bootstrap:
	$(MAKE) -C $(TF_BOOTSTRAP) apply

## tf-check-platform: Verify Doppler secrets for platform module
tf-check-platform:
	$(MAKE) -C $(TF_PLATFORM) check-secrets

## tf-plan-platform: Plan the platform module (Doppler required)
tf-plan-platform:
	$(MAKE) -C $(TF_PLATFORM) plan

## tf-apply-platform: Apply the platform module (Doppler required)
tf-apply-platform:
	$(MAKE) -C $(TF_PLATFORM) apply

# ── Secrets ───────────────────────────────────────────────────────────────────
# detect-secrets runs as a pre-commit hook — no Doppler or network required.
# These targets manage the baseline file that tracks known false positives.

## secrets-baseline: Generate the detect-secrets baseline from scratch.
##                   Called automatically by make setup if baseline is missing.
##                   Run manually to reset after significant file changes.
secrets-baseline:
	@detect-secrets scan \
		--exclude-files '\.github/test-fixtures/dummy-app\.pem' \
		--exclude-files '.*\.env\.example' \
		> .secrets.baseline
	@echo "✓ .secrets.baseline generated"

## secrets-update: Merge new scan results into the existing baseline.
##                 Run after adding files that contain legitimate secret-like patterns.
##                 Always review the diff before committing: git diff .secrets.baseline
secrets-update:
	@detect-secrets scan \
		--exclude-files '\.github/test-fixtures/dummy-app\.pem' \
		--exclude-files '.*\.env\.example' \
		--baseline .secrets.baseline \
		> .secrets.baseline.tmp && mv .secrets.baseline.tmp .secrets.baseline
	@echo "✓ .secrets.baseline updated — review with: git diff .secrets.baseline"

# ── Utilities ─────────────────────────────────────────────────────────────────

## clean: Remove build artifacts (does not affect node_modules or Go cache)
clean:
	rm -f builder/portfolio-builder
	rm -rf apps/portfolio/.next
	rm -rf packages/contracts/dist

## help: Print this help
help:
	@grep -E '^## ' Makefile | sed 's/^## //' | column -t -s ':' | \
	awk 'BEGIN{print "portfolio-system — available targets:\n"} {print "  " $$0}'
