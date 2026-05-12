# .tflint.hcl — tflint configuration for portfolio-system Terraform modules
#
# Usage:
#   Initialized once by: make setup (runs tflint --init from infra/terraform/)
#   Run manually:        tflint --chdir=infra/terraform/bootstrap
#                        tflint --chdir=infra/terraform/platform
#   Run in CI:           terraform-ci.yml tflint job (runs both modules)
#
# Plugin note: integrations/tflint-ruleset-github has no published releases
# and cannot be installed via tflint --init. The built-in terraform ruleset
# covers all HCL quality gates needed for this project. Re-evaluate if a
# verifiable GitHub provider ruleset becomes available.

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}
