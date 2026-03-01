# ──────────────────────────────────────────────────────────────
# GitHub: Repository secrets for CI/CD workflows
# ──────────────────────────────────────────────────────────────

locals {
  repo_name = split("/", var.github_repo)[1]
}

resource "github_actions_secret" "cloudflare_api_token" {
  repository      = local.repo_name
  secret_name     = "CLOUDFLARE_API_TOKEN"
  plaintext_value = var.cloudflare_api_token
}

resource "github_actions_secret" "cloudflare_account_id" {
  repository      = local.repo_name
  secret_name     = "CLOUDFLARE_ACCOUNT_ID"
  plaintext_value = var.cloudflare_account_id
}

resource "github_actions_secret" "gcp_sa_key" {
  repository      = local.repo_name
  secret_name     = "GCP_SA_KEY"
  plaintext_value = base64decode(google_service_account_key.github_actions.private_key)
}
