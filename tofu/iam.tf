# ──────────────────────────────────────────────────────────────
# GCP IAM: Service account for GitHub Actions + secret access
# ──────────────────────────────────────────────────────────────

# ─── GitHub Actions service account ──────────────────────────

resource "google_service_account" "github_actions" {
  project      = google_project.main.project_id
  account_id   = "github-actions"
  display_name = "GitHub Actions Deployer"

  depends_on = [google_project_service.apis]
}

# Roles needed for building + deploying to Cloud Run
locals {
  deployer_roles = [
    "roles/run.admin",
    "roles/artifactregistry.writer",
    "roles/iam.serviceAccountUser",
  ]
}

resource "google_project_iam_member" "github_actions" {
  for_each = toset(local.deployer_roles)
  project  = google_project.main.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.github_actions.email}"
}

# JSON key for GitHub Actions authentication
resource "google_service_account_key" "github_actions" {
  service_account_id = google_service_account.github_actions.name
}

# ─── Cloud Run default SA → Secret Manager access ────────────
# Cloud Run uses the default compute SA; it needs to read secrets.

data "google_project" "main" {
  project_id = google_project.main.project_id
}

resource "google_secret_manager_secret_iam_member" "cloud_run_access" {
  for_each  = google_secret_manager_secret.secrets
  project   = google_project.main.project_id
  secret_id = each.value.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${data.google_project.main.number}-compute@developer.gserviceaccount.com"
}
