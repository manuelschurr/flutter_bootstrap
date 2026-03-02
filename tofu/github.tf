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

resource "github_actions_secret" "project_name" {
  repository      = local.repo_name
  secret_name     = "PROJECT_NAME"
  plaintext_value = var.project_name
}

resource "github_actions_secret" "gcp_project_id" {
  repository      = local.repo_name
  secret_name     = "GCP_PROJECT_ID"
  plaintext_value = var.gcp_project_id
}

resource "github_actions_secret" "gcp_region" {
  repository      = local.repo_name
  secret_name     = "GCP_REGION"
  plaintext_value = var.gcp_region
}

resource "github_actions_secret" "service_name" {
  repository      = local.repo_name
  secret_name     = "SERVICE_NAME"
  plaintext_value = "${var.project_name}-api"
}

resource "github_actions_secret" "ar_repo" {
  repository      = local.repo_name
  secret_name     = "AR_REPO"
  plaintext_value = var.project_name
}

resource "github_actions_secret" "frontend_domain" {
  repository      = local.repo_name
  secret_name     = "FRONTEND_DOMAIN"
  plaintext_value = "https://${var.domain}"
}

resource "github_actions_secret" "admin_email" {
  repository      = local.repo_name
  secret_name     = "ADMIN_EMAIL"
  plaintext_value = var.admin_email
}

resource "github_actions_secret" "cloud_run_url" {
  repository      = local.repo_name
  secret_name     = "CLOUD_RUN_URL"
  plaintext_value = google_cloud_run_v2_service.api.uri
}
