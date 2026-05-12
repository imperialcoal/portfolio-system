# State Management

## Backend: HCP Terraform (remote)

Both root modules use HCP Terraform as the remote backend. State is never
stored locally.

| Module    | HCP Workspace           | Org            |
|-----------|-------------------------|----------------|
| bootstrap | `portfolio-bootstrap`   | `imperialcoal` |
| platform  | `portfolio-platform`    | `imperialcoal` |

Dashboard: https://app.terraform.io/app/imperialcoal/workspaces

---

## Execution mode

Both workspaces use **CLI-driven** execution mode. You run `make apply` locally;
Terraform executes on your machine and stores state remotely. HCP Terraform does
not run the apply itself — it only holds state and provides locking.

This is intentional: secrets are injected via Doppler locally and never leave
your machine. If you switch to Remote execution mode, you would need to
configure HCP Terraform to pull secrets from Doppler directly, which is a
larger change not currently required.

---

## State locking

HCP Terraform locks state automatically during every plan and apply. If a
second operator attempts to run while a lock is held, Terraform will wait or
error with a lock message showing who holds the lock and when it was acquired.

**For a solo project, lock contention should never occur.** If you see a stale
lock (e.g. after a crashed apply), unlock it via the HCP Terraform UI:

```
Workspaces → portfolio-bootstrap → States → Force unlock
```

Or via CLI:
```bash
terraform force-unlock <lock-id>
```

Use force-unlock only when you are certain no apply is actively running.

---

## State versioning and rollback

HCP Terraform retains full state history. Every apply creates a new state
version. To roll back:

1. Go to the workspace in the HCP Terraform UI
2. Click **States** in the left sidebar
3. Find the version you want to restore
4. Click **Rollback to this version**

This does not undo real infrastructure changes (e.g. a deleted repo stays
deleted). It rolls back Terraform's view of what it manages so the next apply
reflects the correct desired state.

---

## Cross-module state reference

Platform reads bootstrap outputs via `data "terraform_remote_state"`:

```hcl
data "terraform_remote_state" "bootstrap" {
  backend = "remote"
  config = {
    organization = "imperialcoal"
    workspaces   = { name = "portfolio-bootstrap" }
  }
}
```

This means:
- Bootstrap must be applied before platform can init or plan
- Bootstrap outputs are the API contract between the two modules (see `bootstrap/outputs.tf`)
- Renaming or removing a bootstrap output is a breaking change for platform

---

## Recovery from corrupted state

If the remote state is corrupted or you need to start fresh:

1. In HCP Terraform UI, go to the workspace → Settings → Danger Zone → Delete workspace
2. Recreate the workspace with the same name
3. Run `make init` in the affected module to re-register the backend
4. If resources still exist in the real providers, import them:

```bash
# Example — reimport an existing GitHub repo
terraform import github_repository.portfolio_system portfolio-system
terraform import github_repository.portfolio_content portfolio-content
```

See the Terraform docs for the import ID format for each resource type.
For Railway and Vercel resources, check the provider documentation —
import IDs are typically the resource's UUID from the platform dashboard.

---

## Authentication for HCP Terraform

The HCP Terraform API token is stored in `~/.terraform.d/credentials.tfrc.json`
after running `terraform login`. This file is machine-local and never committed.

For CI (drift detection workflow), the token is stored as a GitHub Actions
secret (`TF_API_TOKEN`) and passed to `hashicorp/setup-terraform` via
`cli_config_credentials_token`.
