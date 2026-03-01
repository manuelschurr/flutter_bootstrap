# ──────────────────────────────────────────────────────────────
# GCP: Project, APIs, Artifact Registry, Secret Manager
# ──────────────────────────────────────────────────────────────

# ─── Project ──────────────────────────────────────────────────

resource "google_project" "main" {
  name            = var.project_name
  project_id      = var.gcp_project_id
  billing_account = var.gcp_billing_account

  lifecycle {
    prevent_destroy = true
  }
}

# ─── APIs ─────────────────────────────────────────────────────

locals {
  gcp_apis = [
    "run.googleapis.com",
    "artifactregistry.googleapis.com",
    "secretmanager.googleapis.com",
    "iam.googleapis.com",
  ]
}

resource "google_project_service" "apis" {
  for_each = toset(local.gcp_apis)
  project  = google_project.main.project_id
  service  = each.value

  disable_on_destroy = false
}

# ─── Artifact Registry ───────────────────────────────────────

resource "google_artifact_registry_repository" "docker" {
  project       = google_project.main.project_id
  location      = var.gcp_region
  repository_id = var.project_name
  format        = "DOCKER"
  description   = "${var.project_name} Docker images"

  depends_on = [google_project_service.apis]
}

# ─── Secret Manager ──────────────────────────────────────────

locals {
  secrets = {
    DATABASE_URL         = var.database_url
    GOOGLE_CLIENT_ID     = var.google_client_id
    GOOGLE_CLIENT_SECRET = var.google_client_secret
  }
}

resource "google_secret_manager_secret" "secrets" {
  for_each  = local.secrets
  project   = google_project.main.project_id
  secret_id = each.key

  replication {
    auto {}
  }

  depends_on = [google_project_service.apis]
}

resource "google_secret_manager_secret_version" "secrets" {
  for_each    = local.secrets
  secret      = google_secret_manager_secret.secrets[each.key].id
  secret_data = each.value
}
