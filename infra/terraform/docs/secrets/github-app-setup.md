# GitHub App Setup — Terraform Infrastructure Identity

This document explains how to create and configure the GitHub App used for
Terraform authentication. The App replaces the classic Personal Access Token
(`GITHUB_TERRAFORM_TOKEN`) used in previous versions.

## Why a GitHub App instead of a PAT

| | Classic PAT | GitHub App |
|---|---|---|
| Identity | Your personal account | Machine identity |
| Token lifetime | Long-lived (manual rotation) | Short-lived (auto-rotated by GitHub) |
| Revocation | Revoke entire PAT | Revoke App installation |
| Audit trail | Logged as you | Logged as the App |
| Account dependency | Breaks if your account is suspended | Independent of any human account |
| Scopes | Broad account-level | Granular per-repository |

---

## Step 1 — Create the GitHub App

1. Go to: **https://github.com/settings/apps/new**
   (or for an org: `https://github.com/organizations/imperialcoal/settings/apps/new`)

2. Fill in the required fields:

   | Field | Value |
   |---|---|
   | **GitHub App name** | `imperialcoal-terraform` (must be globally unique) |
   | **Homepage URL** | `https://github.com/imperialcoal` |
   | **Webhook** | Uncheck "Active" — Terraform does not need webhooks |

3. Set **Repository permissions** (leave everything else at "No access"):

   | Permission | Level |
   |---|---|
   | Administration | Read and write |
   | Contents | Read and write |
   | Metadata | Read-only (auto-selected) |
   | Secrets | Read and write |

   > **Why these permissions:**
   > - **Administration**: Create/configure repos, branch protection rules
   > - **Contents**: Read/write files (CODEOWNERS, branch commits)
   > - **Secrets**: Provision GitHub Actions secrets on `portfolio-content`

4. Under **Where can this GitHub App be installed?**, select:
   **Only on this account**

5. Click **Create GitHub App**

---

## Step 2 — Note the App ID

After creation, you land on the App settings page. Copy the **App ID** shown
near the top (a numeric value like `1234567`). This goes into Doppler as
`GITHUB_APP_ID`.

---

## Step 3 — Generate a private key

1. Scroll to the bottom of the App settings page
2. Click **Generate a private key**
3. GitHub downloads a `.pem` file (e.g. `imperialcoal-terraform.2024-01-01.private-key.pem`)
4. Open the file — it contains the full PEM block:

   ```
   -----BEGIN RSA PRIVATE KEY-----
   MIIEo...
   (many lines)
   ...abc=
   -----END RSA PRIVATE KEY-----
   ```

5. Copy the **entire contents** including the header and footer lines.
   This goes into Doppler as `GITHUB_APP_PEM_FILE`.

   > **Important:** Store the `.pem` file securely (e.g. 1Password) and then
   > delete it from your Downloads folder. The private key is in Doppler now.

---

## Step 4 — Install the App on your account

1. In the App settings, click **Install App** in the left sidebar
2. Click **Install** next to your account (`imperialcoal`)
3. Select **Only select repositories**
4. Choose: `portfolio-system` and `portfolio-content`
5. Click **Install**

After installation, you land on the installation settings page. The URL
contains the installation ID:

```
https://github.com/settings/installations/78901234
                                           ^^^^^^^^
                                           This is your GITHUB_APP_INSTALLATION_ID
```

Copy this number. It goes into Doppler as `GITHUB_APP_INSTALLATION_ID`.

---

## Step 5 — Add to Doppler

In the Doppler dashboard (project: `portfolio-system`, config: `terraform`),
add these three secrets:

| Doppler secret name | Value |
|---|---|
| `GITHUB_APP_ID` | The numeric App ID from Step 2 (e.g. `1234567`) |
| `GITHUB_APP_INSTALLATION_ID` | The numeric installation ID from Step 4 (e.g. `78901234`) |
| `GITHUB_APP_PEM_FILE` | The full PEM content from Step 3 (multi-line, include header/footer) |

For `GITHUB_APP_PEM_FILE`, Doppler accepts multi-line values. Paste the entire
PEM block including `-----BEGIN RSA PRIVATE KEY-----` and
`-----END RSA PRIVATE KEY-----`.

---

## Step 6 — Remove the old PAT

Once you have verified that `make check-secrets` and `make plan` work
correctly with the App credentials, revoke the old `GITHUB_TERRAFORM_TOKEN`
classic PAT:

1. Go to: **https://github.com/settings/tokens**
2. Find the token named for Terraform use
3. Click **Delete**

Also remove `GITHUB_TERRAFORM_TOKEN` from the Doppler `terraform` config.

---

## Step 7 — Verify

```bash
cd infra/terraform/bootstrap
make check-secrets
# Should show GITHUB_APP_ID, GITHUB_APP_INSTALLATION_ID, GITHUB_APP_PEM_FILE

make plan
# Should authenticate successfully and show the plan
```

---

## Private key rotation

GitHub App private keys do not auto-expire, but you should rotate them
periodically (every 90 days is a reasonable policy for solo projects).

To rotate:

1. Go to the App settings → generate a new private key
2. Update `GITHUB_APP_PEM_FILE` in Doppler with the new PEM content
3. Run `make plan` in bootstrap to verify the new key works
4. Delete the old private key from the App settings page

The old key is immediately revoked when deleted from the App settings.

---

## Troubleshooting

**`Error: could not refresh installation token`**
→ The `GITHUB_APP_PEM_FILE` value is malformed. Verify the full PEM block is
  pasted including header/footer lines.

**`Error: installation not found`**
→ The `GITHUB_APP_INSTALLATION_ID` is wrong, or the App is not installed on
  the account. Re-check the installation URL.

**`Error: Resource not accessible by integration`**
→ The App is missing a required permission. Go to the App settings, update
  the permission, and re-accept the permission update in the installation
  settings.
