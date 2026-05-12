# Destroy Runbook

This document covers the intentional destruction of infrastructure managed by
Terraform. Read it fully before executing any destroy command.

> **`prevent_destroy = true` is hardcoded on both GitHub repositories.**
> Terraform lifecycle meta-arguments cannot accept variables — this is a
> Terraform language constraint. Protection is always on.
>
> The destroy workflow uses `terraform state rm` to remove resources from
> Terraform's state, then re-applies. This is the correct CLI-driven approach
> for reprovisioning without modifying code.

---

## Repository behavior on destroy: archive, not delete

`archive_on_destroy = true` is set on both GitHub repositories. When Terraform
removes a repo resource from state (via `terraform destroy` or `terraform state rm`),
GitHub archives the repo — making it read-only while preserving all history.

This is intentional:

- GitHub App authentication cannot hard-delete repositories (API constraint)
- Archiving preserves history and is reversible
- No data loss risk from an accidental destroy

To reuse a repo name immediately after destroy: unarchive it from GitHub
settings before re-applying.

---

## Platform destroy (Railway + Vercel)

Destroys Railway and Vercel resources. Does not touch GitHub repos.

```bash
cd infra/terraform/platform
doppler run -- ../scripts/tf.sh platform destroy
```

Type `yes` when prompted.

After destroy, restore `prevent_destroy = true` in `modules/railway/main.tf`
and `modules/vercel/main.tf` before the next apply.

---

## Bootstrap destroy / reprovisioning

Because `prevent_destroy = true` cannot be overridden via variable, the
reprovisioning workflow uses state removal rather than `terraform destroy`.

### Full reprovisioning sequence

```bash
cd infra/terraform/bootstrap

# Step 1 — Remove repo resources from Terraform state
# This does NOT delete anything from GitHub — it only removes Terraform's
# record of managing these resources. The repos remain (or are already gone).
terraform state rm module.github.github_repository.portfolio_system
terraform state rm module.github.github_repository.portfolio_content

# Step 2 — Verify state is clean
terraform state list
# Expected: all remaining resources (branches, protections, secrets)
# or empty if doing a full rebuild

# Step 3 — Re-apply
# Terraform will create new repo resources. If the repos still exist on GitHub
# (e.g. archived), it will import-on-create or error — unarchive first if needed.
make plan
make apply
```

### Full teardown (decommission)

If decommissioning entirely and need all resources gone from HCP state:

```bash
# Remove all bootstrap resources from state one by one
cd infra/terraform/bootstrap
terraform state list | xargs -I{} terraform state rm {}

# Verify
terraform state list  # should be empty

# The HCP workspace retains history but manages nothing
# Do not delete the workspace — it holds run history
```

### After re-apply: push code

```bash
cd ~/portfolio-system
git remote remove origin 2>/dev/null || true
git remote add origin git@github.com:imperialcoal/portfolio-system.git
git push origin main --force-with-lease
```

---

## State location

| Module    | HCP Workspace         | Dashboard                                                                |
| --------- | --------------------- | ------------------------------------------------------------------------ |
| bootstrap | `portfolio-bootstrap` | https://app.terraform.io/app/imperialcoal/workspaces/portfolio-bootstrap |
| platform  | `portfolio-platform`  | https://app.terraform.io/app/imperialcoal/workspaces/portfolio-platform  |

State is stored remotely in HCP Terraform.
See **infra/terraform/docs/state.md** for full state management documentation.
