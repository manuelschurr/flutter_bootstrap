# ──────────────────────────────────────────────────────────────
# Outputs — values needed after apply
# ──────────────────────────────────────────────────────────────

output "gcp_project_id" {
  description = "GCP project ID"
  value       = google_project.main.project_id
}

output "gcp_project_number" {
  description = "GCP project number"
  value       = data.google_project.main.number
}

output "artifact_registry_prefix" {
  description = "Docker image prefix for Artifact Registry"
  value       = "${var.gcp_region}-docker.pkg.dev/${var.gcp_project_id}/${var.project_name}"
}

output "github_actions_sa_email" {
  description = "Service account email for GitHub Actions"
  value       = google_service_account.github_actions.email
}

output "pages_project_name" {
  description = "Cloudflare Pages project name"
  value       = cloudflare_pages_project.frontend.name
}

output "pages_subdomain" {
  description = "Cloudflare Pages *.pages.dev subdomain"
  value       = "${cloudflare_pages_project.frontend.subdomain}.pages.dev"
}

output "frontend_url" {
  description = "Production frontend URL"
  value       = "https://${var.domain}"
}

# ─── Values needed for workflow placeholders ──────────────────
# After `tofu apply`, run `tofu output` to get these values,
# then fill them into the workflow files.

output "workflow_placeholders" {
  description = "Values to fill into the GitHub Actions workflow templates"
  value = {
    "__GCP_PROJECT_ID__" = var.gcp_project_id
    "__GCP_REGION__"     = var.gcp_region
    "__SERVICE_NAME__"   = "${var.project_name}-api"
    "__AR_REPO__"        = var.project_name
    "__PROJECT_NAME__"   = var.project_name
    "__FRONTEND_DOMAIN__" = "https://${var.domain}"
    "__ADMIN_EMAIL__"    = var.admin_email
  }
}
