# portfolio-system

Monorepo for a contract-driven, Git-backed portfolio platform.

```
portfolio-system/        ← this repo
portfolio-content/       ← separate repo, Git CMS (GitHub)
```

## Architecture

```
You (admin)
  ↓  browser → Railway builder (Go+HTMX)
  ↓  session cookie auth
  ↓
Go server serves HTML pages + HTMX fragments
  ↓  GitHub Contents API
  ↓  commits JSON to portfolio-content (main)
  ↓
GitHub Actions (portfolio-content)
  ↓  POST /api/revalidate
  ↓
Public portfolio page (Vercel ISR)
  ↓  reads raw JSON from github.com at build/revalidation time
  ↓
Recruiter (no auth, read-only)
```

**No database. No separate frontend build for the builder.** The builder is a single Docker container — Go serves HTML directly using `html/template` and HTMX handles incremental updates without full-page reloads. Content lives as JSON in `portfolio-content`. Git history is the audit log.

## Why Go + HTMX for the builder?

The builder is an admin tool used by exactly one person. React adds complexity (build step, hydration, client bundle, separate deployment) that buys nothing for this use case. Go's `html/template` + HTMX gives us:

- A single deployable binary with templates and static assets embedded via `go:embed`
- Zero JavaScript build step
- Partial page updates (inline save, live skill editing) without a full SPA
- One Docker container on Railway — no Vercel deployment for the builder

The public portfolio page is still Next.js on Vercel because that's where React shines: static generation, ISR, edge CDN, and SEO.

## Repository layout

```
portfolio-system/
├── builder/                  Go+HTMX builder microservice (→ Railway, Dockerized)
│   ├── main.go               Entry point
│   ├── embed.go              go:embed declarations for templates + static
│   ├── Dockerfile            Multi-stage scratch build
│   ├── Makefile              dev / build / docker targets
│   ├── go.mod
│   ├── internal/
│   │   ├── config/           Env var loading + validation
│   │   ├── contracts/        Go structs mirroring @portfolio/contracts
│   │   ├── github/           GitHub Contents API client
│   │   ├── handlers/         HTTP handlers (pages + HTMX fragments)
│   │   ├── server/           chi router + middleware
│   │   └── templates/        Go html/template files
│   └── static/               app.css + htmx.min.js (embedded)
├── apps/
│   └── portfolio/            Next.js public portfolio page (→ Vercel)
├── packages/
│   └── contracts/            Shared TypeScript types + Zod schemas
└── infra/
    └── terraform/            Provisions GitHub, Railway, Vercel
```

## Prerequisites

- **Go** ≥ 1.22
- **Node.js** ≥ 20 and **pnpm** ≥ 9 (for `apps/portfolio` and `packages/contracts` only)
- **Docker** (for production builds)
- **Terraform** ≥ 1.7 (for infra provisioning)

## Quick start

### 1. Clone and install Node deps (portfolio page + contracts only)

```bash
git clone https://github.com/you/portfolio-system
cd portfolio-system
pnpm install
pnpm --filter @portfolio/contracts build
```

### 2. Configure the builder

```bash
cp builder/.env.example builder/.env
# Fill in ADMIN_SECRET, GITHUB_PORTFOLIO_CONTENT_READ_TOKEN, CONTENT_REPO_OWNER, CONTENT_REPO_NAME
```

### 3. Fetch HTMX and run the builder

```bash
cd builder
make dev
# Fetches htmx.min.js, then: listening on :8080
```

Open http://localhost:8080 — you'll see the login page. Enter your `ADMIN_SECRET`.

### 4. Initialize the content repo

Click "Initialize content repo" on the dashboard, or:

```bash
curl -X POST http://localhost:8080/api/portfolio/initialize \
  -b "admin_token=your-secret"
```

### 5. Run the portfolio page locally

```bash
cp apps/portfolio/.env.example apps/portfolio/.env.local
# Fill in CONTENT_REPO_OWNER, CONTENT_REPO_NAME, GITHUB_PORTFOLIO_CONTENT_READ_TOKEN
pnpm dev:portfolio   # http://localhost:3000
```

## Building the Docker image

```bash
cd builder
make docker
# or: docker build -t portfolio-builder:latest .
```

The Dockerfile fetches HTMX at build time and produces a `scratch`-based image (~10MB).

## Infrastructure provisioning

```bash
cd infra/terraform
cp terraform.tfvars.example terraform.tfvars
# Fill in terraform.tfvars

terraform init
terraform plan
terraform apply
```

Provisions: 2 GitHub repos, 1 Railway project + service (builder), 1 Vercel project (portfolio).

## Contract-driven development

`packages/contracts/src/index.ts` is the canonical schema. `builder/internal/contracts/contracts.go` is a **manual mirror** — any structural change must be applied to both.

### Adding a new field

1. Add to `packages/contracts/src/index.ts` (TypeScript + Zod)
2. Mirror in `builder/internal/contracts/contracts.go` (Go struct)
3. Bump `CURRENT_SCHEMA_VERSION` if breaking
4. Update `portfolio-content/content/portfolio.json` schema version

## Deployment

| Service           | Platform | Trigger                             |
| ----------------- | -------- | ----------------------------------- |
| Builder (Go+HTMX) | Railway  | Push to `main` (Docker auto-deploy) |
| Portfolio page    | Vercel   | Push to `main` + ISR webhook        |
| Content (Git CMS) | GitHub   | Committed to by the builder service |

## Security

- The builder runs behind a login form — `ADMIN_SECRET` is never exposed publicly
- Session cookie is `HttpOnly`, `Secure` (in production), `SameSite=Strict`
- The Railway service URL can be kept private (no public DNS required if using a custom domain)
- The portfolio page is fully public and read-only — it only fetches raw JSON from GitHub

## Secrets needed

| Secret                                | Where set   | Used by                             |
| ------------------------------------- | ----------- | ----------------------------------- |
| `ADMIN_SECRET`                        | Railway     | Builder login form + session cookie |
| `GITHUB_PORTFOLIO_CONTENT_READ_TOKEN` | Railway     | Builder → writes to content repo    |
| `GITHUB_PORTFOLIO_CONTENT_READ_TOKEN` | Vercel      | Portfolio page → reads content repo |
| `REVALIDATE_SECRET`                   | Vercel + GH | ISR webhook auth                    |
