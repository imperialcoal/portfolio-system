# Secrets Architecture — Doppler Config Domains

This project uses Doppler for secrets management. Secrets are never stored in
files, environment files, or version control. No PATs exist anywhere in this
system — all GitHub access uses GitHub App installation tokens.

## Project structure

```
Doppler project: portfolio-system
├── config: terraform    Infrastructure provisioning + GitHub App credentials
├── config: prod         Production runtime (currently not needed — see below)
└── config: dev          Local development secrets
```

---

## Config: `terraform`

**Who uses it:** Terraform (via `scripts/tf.sh`) and Railway (GitHub App credentials
are provisioned into Railway by Terraform and used by the running builder)
**When:** `terraform apply` and at builder runtime
**Access pattern:** `doppler run -- ../scripts/tf.sh <module> <command>`

See [`terraform-config.md`](./terraform-config.md) for the full secret listing.

---

## Config: `prod`

**Who uses it:** Currently not needed as a separate Doppler config.
**Why:** All production runtime secrets flow from Terraform:
- Railway env vars are provisioned by `terraform apply` in platform
- Vercel env vars are provisioned by `terraform apply` in platform
- GitHub Actions secrets on `portfolio-content` are provisioned by Terraform

The `terraform` Doppler config is the single source of truth. If you add
runtime-only secrets in the future (e.g. email API keys, analytics tokens),
create a `prod` config and inject them via Doppler's native Railway/Vercel
integrations.

---

## Config: `dev`

**Who uses it:** Local development only
**When:** Running the builder or portfolio page locally
**Access pattern:** `doppler run --config dev -- go run .`

| Secret name | Description |
|---|---|
| `ADMIN_SECRET` | Local admin password — anything works, e.g. `localdevsecret123456789012345` |
| `GITHUB_APP_ID` | Same App ID as terraform config — the App is already installed |
| `GITHUB_APP_INSTALLATION_ID` | Same installation ID as terraform config |
| `GITHUB_APP_PEM_FILE` | Same PEM key as terraform config — or generate a separate dev key |
| `CONTENT_REPO_OWNER` | Your GitHub username |
| `CONTENT_REPO_NAME` | `portfolio-content` |
| `CONTENT_REPO_BRANCH` | `dev` — never point local dev at `main` |
| `PORTFOLIO_URL` | `http://localhost:3000` |

**Note on dev branch access:** The `dev` config should write to a `dev` branch
of `portfolio-content`. Ensure your GitHub App installation has access to
`portfolio-content` (it does — you granted "All repositories" during install).

---

## Separation principles

1. **No PATs anywhere.** All GitHub access uses App installation tokens minted
   at runtime. The Go builder signs a JWT, calls the GitHub API, receives a
   1-hour token, caches it, and refreshes it automatically.

2. **Infrastructure secrets stay in `terraform` config.** `RAILWAY_TERRAFORM_TOKEN`
   and `VERCEL_TERRAFORM_TOKEN` are never seen by running applications.

3. **portfolio-content is public by design.** The Vercel portfolio page reads
   content from `raw.githubusercontent.com` without any authentication.
   This is intentional — recruiters should always be able to access it.

4. **Rotation is per-domain.** Rotating `RAILWAY_TERRAFORM_TOKEN` has no impact
   on the running builder. Rotating `GITHUB_APP_PEM_FILE` triggers a Railway
   redeploy (Terraform updates the env var) but no downtime.
