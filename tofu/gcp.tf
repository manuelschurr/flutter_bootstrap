# ──────────────────────────────────────────────────────────────
# GCP: Project, APIs, Artifact Registry, Secret Manager
# ──────────────────────────────────────────────────────────────

# ─── APIs ─────────────────────────────────────────────────────
# Project is created manually — Tofu manages everything inside it.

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
  project  = var.gcp_project_id
  service  = each.value

  disable_on_destroy = false
}

# ─── Artifact Registry ───────────────────────────────────────

resource "google_artifact_registry_repository" "docker" {
  project       = var.gcp_project_id
  location      = var.gcp_region
  repository_id = var.project_name
  format        = "DOCKER"
  description   = "${var.project_name} Docker images"

  depends_on = [google_project_service.apis]
}

# ─── Cloud Run Service (skeleton) ────────────────────────────
# Tofu creates the service so the URL is known upfront.
# GitHub Actions manages the actual image and configuration.

resource "google_cloud_run_v2_service" "api" {
  name     = "${var.project_name}-api"
  location = var.gcp_region
  project  = var.gcp_project_id
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello"
    }
  }

  lifecycle {
    ignore_changes = [
      template,
      client,
      client_version,
    ]
  }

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
  project   = var.gcp_project_id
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
