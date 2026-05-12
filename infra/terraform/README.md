# infra/terraform

Production-grade two-root-module Terraform setup for the portfolio system.

```
infra/terraform/
├── scripts/
│   └── tf.sh             Doppler→Terraform variable bridge (scoped per module)
├── bootstrap/            Root module 1 — GitHub repos, branches, secrets, CODEOWNERS
├── platform/             Root module 2 — Railway service, Vercel project, PORTFOLIO_URL
├── modules/
│   ├── shared/           URL normalization and github_owner normalization
│   ├── github/           Repos, branch protection, REVALIDATE_SECRET, CODEOWNERS
│   ├── railway/          Project, service, environment variables
│   └── vercel/           Project, environment variables
└── docs/
    ├── state.md          State backend, locking, versioning, recovery
    └── secrets/          Doppler config domains, secret reference, GitHub App setup
```

---

## Architecture

```mermaid
graph TD
    subgraph bootstrap["bootstrap — GitHub (HCP: portfolio-bootstrap)"]
        BR[github_repository × 2]
        BB[github_branch: dev]
        BP[github_branch_protection × 3]
        BS[github_actions_secret: REVALIDATE_SECRET]
        BC[github_repository_file: CODEOWNERS]
    end

    subgraph platform["platform — Railway + Vercel (HCP: portfolio-platform)"]
        PR[railway_project]
        PS[railway_service]
        PV[railway_variable × 6]
        VP[vercel_project]
        VE[vercel_project_environment_variable × 5]
        PU[github_actions_secret: PORTFOLIO_URL]
    end

    subgraph hcp["HCP Terraform"]
        WB[portfolio-bootstrap workspace]
        WP[portfolio-platform workspace]
    end

    subgraph doppler["Doppler: portfolio-system / terraform"]
        D1[GITHUB_APP_ID + INSTALLATION_ID + PEM_FILE]
        D2[REVALIDATE_SECRET]
        D3[RAILWAY_TERRAFORM_TOKEN]
        D4[VERCEL_TERRAFORM_TOKEN]
        D5[ADMIN_SECRET]
        D6[GITHUB_PORTFOLIO_CONTENT_*_TOKEN × 2]
    end

    D1 --> |tf.sh: both modules| bootstrap
    D2 --> |tf.sh: both modules| bootstrap
    D1 --> |tf.sh: both modules| platform
    D2 --> |tf.sh: both modules| platform
    D3 & D4 & D5 & D6 --> |tf.sh: platform only| platform

    bootstrap -->|remote state output: portfolio_content_repo_name| platform
    bootstrap --> WB
    platform --> WP
```

---

## Why bootstrap and platform are separate root modules

Railway and Vercel require their GitHub App to be installed before Terraform
can link a service to a repository. Separating into two root modules enforces
the correct sequence structurally. Each has its own HCP Terraform workspace,
its own provider configuration, and its own Makefile. No `count = 0` gating,
no accidental destruction risk.

## Who owns what

| Resource                                  | Module    | Why                                         |
| ----------------------------------------- | --------- | ------------------------------------------- |
| GitHub repos, branches, branch protection | bootstrap | Must exist before platform can link to them |
| CODEOWNERS file                           | bootstrap | Repo-level, created at repo time            |
| `REVALIDATE_SECRET` Actions secret        | bootstrap | ISR auth, independent of Vercel URL         |
| `PORTFOLIO_URL` Actions secret            | platform  | Platform knows the real Vercel URL          |
| Railway project + service + vars          | platform  | Requires Railway GitHub App install         |
| Vercel project + env vars                 | platform  | Requires Vercel GitHub App install          |

---

## Secrets

Secrets never live in this repository. Domain model: **docs/secrets/README.md**

`scripts/tf.sh` exports are **scoped per module** — bootstrap only receives
what it needs, platform receives the full set:

| Doppler secret                           | bootstrap | platform |
| ---------------------------------------- | --------- | -------- |
| `GITHUB_APP_ID`                          | ✓         | ✓        |
| `GITHUB_APP_INSTALLATION_ID`             | ✓         | ✓        |
| `GITHUB_APP_PEM_FILE`                    | ✓         | ✓        |
| `REVALIDATE_SECRET`                      | ✓         | ✓        |
| `RAILWAY_TERRAFORM_TOKEN`                | —         | ✓        |
| `VERCEL_TERRAFORM_TOKEN`                 | —         | ✓        |
| `ADMIN_SECRET`                           | —         | ✓        |
| `GITHUB_PORTFOLIO_CONTENT_BUILDER_TOKEN` | —         | ✓        |
| `GITHUB_PORTFOLIO_CONTENT_READ_TOKEN`    | —         | ✓        |

Full mapping: `doppler-secrets-reference.txt`

**One-time Doppler setup per machine:**

```bash
doppler login
cd infra/terraform/bootstrap && doppler setup   # config: terraform
cd infra/terraform/platform  && doppler setup   # config: terraform
```

---

## State

Remote state via HCP Terraform. Both modules use separate workspaces.
See **docs/state.md** for locking, versioning, and recovery procedures.

---

## CI pipeline

Runs on every push/PR touching `infra/terraform/**`:

| Job        | Blocking | Description                              |
| ---------- | -------- | ---------------------------------------- |
| `fmt`      | ✅       | `terraform fmt -check -recursive`        |
| `validate` | ✅       | `terraform validate` with real dummy PEM |
| `checkov`  | Advisory | Policy enforcement, SARIF upload         |
| `tflint`   | Advisory | Provider-aware lint                      |
| `tfsec`    | Advisory | Security scan, SARIF upload              |

Drift detection runs on a separate daily schedule (`terraform-drift.yml`).

---

## Pre-commit hooks

```bash
# pre-commit is managed by make setup — do not install manually with pip.
# If hooks are missing, run from the repo root:
make hooks
```

Hooks: `terraform_fmt`, `terraform_validate`, `tflint`, `go-fmt`, `go-vet`,
`detect-secrets`. See `.pre-commit-config.yaml` at the repo root.

---

## Phase 1 — Bootstrap

```bash
cd infra/terraform/bootstrap
make check-secrets   # verify all secrets are in Doppler
make init
make plan
make apply
```

Follow the `next_steps` output before continuing.

---

## Between phases — one-time manual steps

1. Push code to `portfolio-system`
2. Install Railway GitHub App → https://railway.com/account (grant access to `portfolio-system`)
3. Install Vercel GitHub App → https://vercel.com/imperialcoals-projects/~/integrations (grant access to `portfolio-system`)
4. Update `platform/platform.auto.tfvars` with real domain values

---

## Phase 2 — Platform

```bash
cd infra/terraform/platform
make check-secrets
make init
make plan
make apply
```

Follow the `post_apply_checklist` output to complete setup.

---

## Updating the portfolio URL

When Vercel assigns a real URL after the first deploy:

1. Update `platform/platform.auto.tfvars`: `vercel_portfolio_domain = "real.vercel.app"`
2. `cd platform && make apply`

This single apply updates three things atomically:

- `PORTFOLIO_URL` Railway environment variable
- `PORTFOLIO_URL` Vercel environment variable (if used)
- `PORTFOLIO_URL` GitHub Actions secret on `portfolio-content`

No bootstrap re-apply needed.

---

## Destroy procedure

See **docs/secrets/destroy-runbook.md**.

---

## Subsequent applies

```bash
# GitHub repo settings, branches, REVALIDATE_SECRET:
cd infra/terraform/bootstrap && make apply

# Railway, Vercel, PORTFOLIO_URL, all other platform resources:
cd infra/terraform/platform && make apply
```

Always `make plan` first.
