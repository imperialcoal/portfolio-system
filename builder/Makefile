.PHONY: dev build tidy fetch-htmx docker lint

HTMX_VERSION := 1.9.12
HTMX_URL     := https://unpkg.com/htmx.org@$(HTMX_VERSION)/dist/htmx.min.js
BINARY       := portfolio-builder

# ── First-time setup ──────────────────────────────────────────────────────────
# Run this once after cloning to download dependencies and HTMX.
setup: tidy fetch-htmx

tidy:
	go mod tidy

fetch-htmx:
	curl -sL $(HTMX_URL) -o static/htmx.min.js
	@echo "HTMX $(HTMX_VERSION) saved to static/htmx.min.js"

# ── Development ───────────────────────────────────────────────────────────────
dev:
	go run .

# ── Production build ──────────────────────────────────────────────────────────
build:
	CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
	  go build -ldflags="-w -s" -o $(BINARY) .

# ── Docker ────────────────────────────────────────────────────────────────────
docker:
	docker build -t portfolio-builder:latest .

docker-run:
	docker run --rm -p 8080:8080 --env-file .env portfolio-builder:latest

# ── Quality ───────────────────────────────────────────────────────────────────
lint:
	go vet ./...
