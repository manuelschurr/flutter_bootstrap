# ──────────────────────────────────────────────────────────────
# OpenTofu / Terraform configuration
# ──────────────────────────────────────────────────────────────

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
  }

  # Local state (simplest for personal projects).
  # To use GCS remote state instead, uncomment below and run:
  #   gsutil mb -l <region> gs://<project>-tfstate
  #
  # backend "gcs" {
  #   bucket = "<project>-tfstate"
  #   prefix = "infrastructure"
  # }
}

# ─── Providers ────────────────────────────────────────────────

provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
  # Auth: uses Application Default Credentials.
  # Run `gcloud auth application-default login` before applying.
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

provider "github" {
  token = var.github_token
  owner = split("/", var.github_repo)[0]
}
