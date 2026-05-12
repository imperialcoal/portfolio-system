# Doppler Config: `terraform`

**Project:** `portfolio-system`
**Config:** `terraform`
**Dashboard:** https://dashboard.doppler.com/workplace/projects/portfolio-system/configs/terraform

This config contains secrets used exclusively by Terraform during provisioning
and the GitHub App credentials used by the builder at runtime. No PATs exist
anywhere in this system.

---

## GitHub App auth model (all layers)

| Layer | Auth mechanism |
|---|---|
| Terraform → GitHub | GitHub App credentials via `tf.sh` → `TF_VAR_github_app_*` |
| Railway builder → GitHub | GitHub App credentials injected as Railway env vars → builder mints installation tokens |
| Vercel page → GitHub | None — `portfolio-content` is public; raw.githubusercontent.com serves files without auth |

The Go builder signs a JWT with the PEM key, exchanges it for a 1-hour
installation access token via the GitHub API, caches it in memory, and refreshes
it 5 minutes before expiry. No long-lived credential is stored anywhere.

---

## Secret reference

### Required by `bootstrap` + `platform`

| Doppler name | Maps to (`tf.sh`) | Also used at runtime | Description |
|---|---|---|---|
| `GITHUB_APP_ID` | `TF_VAR_github_app_id` | Railway env var | GitHub App numeric ID |
| `GITHUB_APP_INSTALLATION_ID` | `TF_VAR_github_app_installation_id` | Railway env var | Installation ID for your account |
| `GITHUB_APP_PEM_FILE` | `TF_VAR_github_app_pem_file` | Railway env var | Full PEM private key |
| `REVALIDATE_SECRET` | `TF_VAR_revalidate_secret` | GitHub Actions secret | ISR webhook auth (min 32 chars) |

### Required by `platform` only

| Doppler name | Maps to (`tf.sh`) | Description |
|---|---|---|
| `RAILWAY_TERRAFORM_TOKEN` | `TF_VAR_railway_token` | Railway API token for Terraform provisioning |
| `VERCEL_TERRAFORM_TOKEN` | `TF_VAR_vercel_token` | Vercel API token for Terraform provisioning |
| `ADMIN_SECRET` | `TF_VAR_admin_secret` | Builder login password (min 32 chars) |

### Secrets removed from this config

These were removed when the architecture migrated to GitHub App runtime auth:

| Removed secret | Reason |
|---|---|
| `GITHUB_PORTFOLIO_CONTENT_BUILDER_TOKEN` | Replaced by App installation tokens minted by the Go builder |
| `GITHUB_PORTFOLIO_CONTENT_READ_TOKEN` | `portfolio-content` is public; Vercel reads it without auth |

If these still exist in your Doppler config, delete them now:
```bash
doppler secrets delete \
  GITHUB_PORTFOLIO_CONTENT_BUILDER_TOKEN \
  GITHUB_PORTFOLIO_CONTENT_READ_TOKEN \
  --config terraform
```

---

## GitHub App permissions

The `imperialcoal-portfolio-system-terraform` App requires:

| Permission | Level | Used by |
|---|---|---|
| Administration | Read and write | Terraform: repo creation, branch protection |
| Contents | Read and write | Terraform: CODEOWNERS; Builder: read/write content files |
| Metadata | Read-only | Auto-selected |
| Secrets | Read and write | Terraform: Actions secrets on portfolio-content |

---

## Rotation procedure

### GitHub App private key (`GITHUB_APP_PEM_FILE`)
1. App settings → generate new private key
2. Update `GITHUB_APP_PEM_FILE` in Doppler
3. Run `make plan` in bootstrap to verify Terraform auth
4. Railway auto-redeploys the builder with the new key (env var updated by Terraform)
5. Delete the old key from App settings (immediately revoked)

Recommended: every 90 days.

### `REVALIDATE_SECRET`
1. `openssl rand -hex 32`
2. Update in Doppler
3. `cd bootstrap && make apply` — updates GitHub Actions secret on portfolio-content
4. `cd platform && make apply` — updates Vercel env var

### `ADMIN_SECRET`
1. `openssl rand -hex 32`
2. Update in Doppler
3. `cd platform && make apply` — Railway auto-redeploys builder

---

## Access control

Only the infrastructure operator should access this config. Application
developers use the `dev` config. See `docs/secrets/README.md`.
