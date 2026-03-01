# ──────────────────────────────────────────────────────────────
# Input variables — fill these in terraform.tfvars
# ──────────────────────────────────────────────────────────────

# ─── Project ──────────────────────────────────────────────────

variable "project_name" {
  description = "Short project name, used for resource naming (e.g. calfred)"
  type        = string
}

variable "gcp_project_id" {
  description = "GCP project ID (may differ from project name if taken)"
  type        = string
}

variable "gcp_billing_account" {
  description = "GCP billing account ID (from https://console.cloud.google.com/billing)"
  type        = string
}

variable "gcp_region" {
  description = "GCP region for Cloud Run and Artifact Registry"
  type        = string
  default     = "europe-west1"
}

# ─── Domain / Cloudflare ──────────────────────────────────────

variable "domain" {
  description = "Production domain (e.g. calfred.de)"
  type        = string
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token with Pages + DNS edit permissions"
  type        = string
  sensitive   = true
}

variable "cloudflare_account_id" {
  description = "Cloudflare account ID (Dashboard → Overview → right sidebar)"
  type        = string
}

variable "cloudflare_zone_id" {
  description = "Cloudflare zone ID for your domain (Dashboard → domain → Overview → right sidebar)"
  type        = string
}

# ─── GitHub ───────────────────────────────────────────────────

variable "github_token" {
  description = "GitHub Personal Access Token (needs repo + secrets scope)"
  type        = string
  sensitive   = true
}

variable "github_repo" {
  description = "GitHub repository in owner/repo format (e.g. manuelschurr/calfred)"
  type        = string
}

# ─── Application Secrets ─────────────────────────────────────

variable "admin_email" {
  description = "Email address allowed to log in as admin (Google login)"
  type        = string
}

variable "database_url" {
  description = "PostgreSQL connection string (e.g. from Neon)"
  type        = string
  sensitive   = true
}

variable "google_client_id" {
  description = "Google OAuth 2.0 Client ID"
  type        = string
}

variable "google_client_secret" {
  description = "Google OAuth 2.0 Client Secret"
  type        = string
  sensitive   = true
}
