# ──────────────────────────────────────────────────────────────
# Cloudflare: Pages project + custom domain
# ──────────────────────────────────────────────────────────────

resource "cloudflare_pages_project" "frontend" {
  account_id        = var.cloudflare_account_id
  name              = var.project_name
  production_branch = "main"
}

resource "cloudflare_pages_domain" "custom_domain" {
  account_id   = var.cloudflare_account_id
  project_name = cloudflare_pages_project.frontend.name
  domain       = var.domain
}

# DNS record for the Pages custom domain
resource "cloudflare_record" "pages_cname" {
  zone_id = var.cloudflare_zone_id
  name    = "@"
  content = "${cloudflare_pages_project.frontend.name}.pages.dev"
  type    = "CNAME"
  proxied = true
}

# Optional: www → redirect to apex
resource "cloudflare_record" "www_cname" {
  zone_id = var.cloudflare_zone_id
  name    = "www"
  content = var.domain
  type    = "CNAME"
  proxied = true
}
