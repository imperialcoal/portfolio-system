# Local development setup

This document covers the developer infrastructure layer for `portfolio-system`.

Two supported paths:

| Path                                         | When to use                                 |
| -------------------------------------------- | ------------------------------------------- |
| **Native (WSL2 + Ubuntu)** — `make setup`    | Daily development                           |
| **Devcontainer** — open in VS Code container | New machine, broken environment, onboarding |

---

## Prerequisites

### Native path (WSL2)

Install these on your Windows host before anything else:

- **WSL2** with Ubuntu 22.04 LTS or 24.04 LTS
- **Docker Desktop** with WSL2 backend enabled ([docs](https://docs.docker.com/desktop/wsl/))
- **VS Code** with the [Remote - WSL](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-wsl) extension

Everything else — Go, Node, Terraform, Doppler, etc. — is installed by `make setup`.

### Devcontainer path

Install these on your host (Windows, macOS, Linux):

- **Docker Desktop** (or Docker Engine on Linux)
- **VS Code** with the [Dev Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) extension

---

## Native path — first-time setup

```bash
# 1. Clone the repo (inside WSL2)
git clone git@github.com:imperialcoal/portfolio-system.git
cd portfolio-system

# 2. Bootstrap the toolchain
make setup
```

`make setup` is idempotent — safe to re-run after pulling. It:

- Installs Go, Node.js, pnpm, Python, pre-commit, Terraform, tflint, Doppler CLI, GitHub CLI
- Installs pre-commit git hooks (commit + push)
- Runs `pnpm install` and `go mod download`
- Checks Doppler auth and prints login instructions if needed
- Fetches the HTMX static asset
- Generates `.secrets.baseline` if it does not exist (required for detect-secrets hook)
- Runs `make doctor` to confirm everything is healthy

### Version pinning

All tool versions are pinned in **`infra/dev/versions.env`**. This file is the single source of truth — both `bootstrap.sh` (native path) and `infra/dev/Dockerfile` (container path) source it.

To upgrade a tool version:

1. Update `infra/dev/versions.env`
2. Update `infra/dev/Dockerfile`'s matching `ARG` default _and_ `.devcontainer/devcontainer.json`'s `build.args`
3. Run `make setup` to apply locally
4. Rebuild the devcontainer if using it

### SSH key setup (required for cloning and pushing)

The project uses SSH for all GitHub operations. Before cloning, configure SSH:

```bash
# Generate auth and signing keys
ssh-keygen -t ed25519 -C "github-auth" -f ~/.ssh/github_auth
ssh-keygen -t ed25519 -C "github-signing" -f ~/.ssh/github_signing

# Configure SSH to route github.com through the auth key
cat >> ~/.ssh/config << SSHEOF
Host github.com
  HostName github.com
  User git
  IdentityFile ~/.ssh/github_auth
  IdentitiesOnly yes
SSHEOF

# Configure git to sign all commits
git config --global gpg.format ssh
git config --global user.signingkey ~/.ssh/github_signing.pub
git config --global commit.gpgsign true
git config --global tag.gpgsign true

# Configure allowed signers for local signature verification
echo "$(git config --global user.email) namespaces=\"git\" $(cat ~/.ssh/github_signing.pub)" > ~/.ssh/allowed_signers
git config --global gpg.ssh.allowedSignersFile ~/.ssh/allowed_signers
```

Add both public keys to GitHub:

- `~/.ssh/github_auth.pub` at https://github.com/settings/ssh/new as an **Authentication Key**
- `~/.ssh/github_signing.pub` at https://github.com/settings/ssh/new as a **Signing Key**

Verify: `ssh -T git@github.com` should return `Hi imperialcoal! You've successfully authenticated`.

### Doppler setup (required for running the builder)

```bash
# Log in (browser-based OAuth)
doppler login

# Link this working directory to the portfolio-system project
doppler setup --project portfolio-system --config dev
```

After setup, run the builder with secrets injected:

```bash
doppler run -- make dev
```

---

## Devcontainer path

```
1. Open the repo in VS Code
2. Command Palette → "Dev Containers: Reopen in Container"
3. Wait for the image to build and `make setup` to run
4. Done
```

The container provides an identical toolchain to the native path, fully pinned. All VS Code extensions are installed automatically. The repo is mounted at `/workspace`.

To authenticate Doppler inside the container:

```bash
doppler login
doppler setup --project portfolio-system --config dev
```

---

## Daily development

```bash
# Start the Go builder (port 8080)
doppler run -- make dev

# Start the Next.js portfolio page (port 3000) in a second terminal
doppler run -- make dev-portfolio
```

---

## Environment health check

```bash
make doctor
```

This is read-only — it only checks, never installs. Run it any time to verify your environment.

Sample output:

```
✓  Go              1.26
✓  Node.js         v24.x
✓  pnpm            10.33.0
✓  Python          3.12.x
✓  pre-commit      4.6.0
✓  Git hooks       installed (pre-commit managed)
✓  Terraform       1.15.0
✓  tflint          0.62.0
✓  Doppler CLI     3.x.x
✓  Doppler auth    you@example.com
✓  GitHub CLI      2.x.x
✓  Docker          29.x.x  (daemon running)
✓  HTMX asset      builder/static/htmx.min.js present
✓  JS deps         node_modules present
```

---

## Available Make targets

```bash
make help
```

Key targets:

| Target                    | Description                                   |
| ------------------------- | --------------------------------------------- |
| `make setup`              | First-time toolchain install (idempotent)     |
| `make doctor`             | Verify environment health                     |
| `make dev`                | Start Go builder on port 8080                 |
| `make dev-portfolio`      | Start portfolio page on port 3000             |
| `make build`              | Build all artefacts                           |
| `make lint`               | Run all linters                               |
| `make docker`             | Build the builder Docker image                |
| `make secrets-baseline`   | Generate detect-secrets baseline from scratch |
| `make secrets-update`     | Update baseline after intentional changes     |
| `make tf-plan-bootstrap`  | Terraform plan — bootstrap module             |
| `make tf-apply-bootstrap` | Terraform apply — bootstrap module            |
| `make tf-plan-platform`   | Terraform plan — platform module              |
| `make tf-apply-platform`  | Terraform apply — platform module             |

---

## Troubleshooting

**`make setup` fails on a tool install**
Re-run `make setup` — it's idempotent and will retry. If it keeps failing, open the devcontainer as a fallback.

**`doppler run` fails with "token not found"**
Run `doppler login` and `doppler setup` again.

**Go binary not found after install**
Add to your `~/.bashrc`:

```bash
export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin
```

Then `source ~/.bashrc`.

**Environment works natively but not in container**
Rebuild the container: Command Palette → "Dev Containers: Rebuild Container".
