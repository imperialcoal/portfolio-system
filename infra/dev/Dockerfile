# infra/dev/Dockerfile
#
# Devcontainer image for portfolio-system.
# Provides the complete pinned toolchain in a reproducible container.
#
# This is the Dockerfile referenced by .devcontainer/devcontainer.json.
# All version pins come from versions.env — update there, not here directly.
#
# Base: official Go image on Debian Bookworm (Ubuntu-compatible packages)
# We use Go as the base because the builder is the most complex native build.
# Node, Terraform, and other tools are layered on top.

# ── Load version ARGs (passed by devcontainer.json build.args) ────────────────
ARG GO_VERSION=1.26
ARG NODE_VERSION=24
ARG PNPM_VERSION=10.33.0
ARG TERRAFORM_VERSION=1.15.0
ARG TFLINT_VERSION=0.62.0
ARG PRECOMMIT_VERSION=4.6.0

# ── Base: Go on Debian Bookworm ───────────────────────────────────────────────
FROM golang:${GO_VERSION}-bookworm

ARG NODE_VERSION
ARG PNPM_VERSION
ARG TERRAFORM_VERSION
ARG TFLINT_VERSION
ARG PRECOMMIT_VERSION

# ── System packages ───────────────────────────────────────────────────────────
RUN apt-get update && apt-get install -y --no-install-recommends \
  curl \
  git \
  build-essential \
  ca-certificates \
  gnupg \
  lsb-release \
  unzip \
  wget \
  jq \
  python3 \
  python3-venv \
  pipx \
  sudo \
  && rm -rf /var/lib/apt/lists/*

# ── Node.js (via NodeSource) ──────────────────────────────────────────────────
RUN curl -fsSL "https://deb.nodesource.com/setup_${NODE_VERSION}.x" | bash - \
  && apt-get install -y nodejs \
  && rm -rf /var/lib/apt/lists/*

# ── pnpm ──────────────────────────────────────────────────────────────────────
RUN npm install -g "pnpm@${PNPM_VERSION}" --silent

# ── Terraform (exact pin) ─────────────────────────────────────────────────────
RUN TF_ZIP="terraform_${TERRAFORM_VERSION}_linux_amd64.zip" \
  && curl -fsSL "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/${TF_ZIP}" \
  -o "/tmp/${TF_ZIP}" \
  && unzip "/tmp/${TF_ZIP}" -d /usr/local/bin/ \
  && rm "/tmp/${TF_ZIP}" \
  && terraform version

# ── tflint (exact pin) ────────────────────────────────────────────────────────
RUN TFLINT_ZIP="tflint_linux_amd64.zip" \
  && curl -fsSL "https://github.com/terraform-linters/tflint/releases/download/v${TFLINT_VERSION}/${TFLINT_ZIP}" \
  -o "/tmp/${TFLINT_ZIP}" \
  && unzip "/tmp/${TFLINT_ZIP}" -d /usr/local/bin/ \
  && rm "/tmp/${TFLINT_ZIP}" \
  && tflint --version

# ── Doppler CLI ───────────────────────────────────────────────────────────────
RUN curl -sLf --retry 3 --tlsv1.2 --proto '=https' \
  'https://packages.doppler.com/public/cli/gpg.DE2A7741A397C129.key' \
  | gpg --dearmor -o /usr/share/keyrings/doppler-archive-keyring.gpg \
  && echo "deb [signed-by=/usr/share/keyrings/doppler-archive-keyring.gpg] \
  https://packages.doppler.com/public/cli/deb/debian any-version main" \
  > /etc/apt/sources.list.d/doppler-cli.list \
  && apt-get update && apt-get install -y doppler \
  && rm -rf /var/lib/apt/lists/*

# ── GitHub CLI ────────────────────────────────────────────────────────────────
RUN curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
  | dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg \
  && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] \
  https://cli.github.com/packages stable main" \
  > /etc/apt/sources.list.d/github-cli.list \
  && apt-get update && apt-get install -y gh \
  && rm -rf /var/lib/apt/lists/*

# ── pre-commit (via pipx) ─────────────────────────────────────────────────────
ENV PIPX_HOME=/opt/pipx \
  PIPX_BIN_DIR=/usr/local/bin
RUN pipx install "pre-commit==${PRECOMMIT_VERSION}"

# ── Go PATH ───────────────────────────────────────────────────────────────────
ENV PATH=$PATH:/usr/local/go/bin:/root/go/bin

# ── Version verification layer ────────────────────────────────────────────────
# This RUN is intentionally last — it catches any broken installs at build time.
# A failed container build is better than a broken dev environment.
RUN go version \
  && node --version \
  && pnpm --version \
  && terraform version \
  && tflint --version \
  && doppler --version \
  && gh --version \
  && pre-commit --version

# ── Working directory ─────────────────────────────────────────────────────────
WORKDIR /workspace
