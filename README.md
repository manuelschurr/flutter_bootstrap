# Infrastructure Bootstrap Template

Deploy a **Flutter web frontend** (Cloudflare Pages) + **Dart shelf backend** (GCP Cloud Run) with automated CI/CD via GitHub Actions, managed by OpenTofu.

## Architecture

```
 ┌──────────────┐     ┌─────────────────┐     ┌──────────────┐
 │  Cloudflare  │     │  Google Cloud   │     │    Neon      │
 │  Pages       │───▶│  Run            │────▶│  PostgreSQL  │
 │  (Frontend)  │     │  (Backend API)  │     │  (Database)  │
 │  domain.com  │     │  *.run.app      │     │  *.neon.tech │
 └──────────────┘     └─────────────────┘     └──────────────┘
        ▲                      ▲
        │                      │
        └──── GitHub Actions ──┘
              (CI/CD on push to main)
```

## How to use this template

In a new project (empty directory), use `git clone https://github.com/manuelschurr/flutter_bootstrap.git . --depth 1` to copy the contents of this repository into your new project. `rm -rf .git` removes the git repository so you can initialize a new repo.


After copying, your project should look like:

```
.github/workflows/                ← the CI/CD workflows
├── deploy-frontend.yml           Flutter web → Cloudflare Pages
└── deploy-backend.yml            Dart server → Cloud Run

lib/                              ← Flutter frontend
├── main.dart                     App entry point
├── screens/
│   └── login_page.dart           Login page UI
└── services/
    └── api_service.dart          Backend API client

server/                           ← Dart backend
├── bin/
│   └── server.dart               Server entry point
├── lib/
│   ├── middleware/
│   │   └── auth_middleware.dart  Authentication middleware
│   └── routes/
│       └── auth_routes.dart      Auth endpoints (Google OAuth)
├── Dockerfile                    Container build for Cloud Run
├── .dockerignore
├── pubspec.yaml
└── pubspec.lock

tofu/                             ← IaC, run `tofu` from here
├── main.tf                       Providers (GCP, Cloudflare, GitHub)
├── variables.tf                  All input variables
├── terraform.tfvars.example      The one file you fill in
├── gcp.tf                        APIs, Artifact Registry, Cloud Run skeleton, Secrets
├── iam.tf                        Service account + IAM bindings
├── cloudflare.tf                 Pages project + DNS
├── github.tf                     GitHub Actions secrets (all of them)
├── outputs.tf                    Values needed after apply
└── .gitignore                    Excludes tfvars + state files

web/                              ← Flutter web shell
├── index.html
├── manifest.json
├── favicon.png
└── icons/                        PWA icons
```

You can then initialize a git repository and start building on top of this template.

---

## Prerequisites (install once)

| Tool | Install | Verify |
|---|---|---|
| **OpenTofu** | [opentofu.org/docs/intro/install](https://opentofu.org/docs/intro/install/) | `tofu --version` |
| **gcloud CLI** | [cloud.google.com/sdk/docs/install](https://cloud.google.com/sdk/docs/install) | `gcloud --version` |
| **Git** | [git-scm.com](https://git-scm.com/) | `git --version` |

Accounts needed: **Google Cloud**, **Cloudflare** (free), **GitHub**, **Neon** (free tier).

---

## Step-by-step Setup

### 1. Manual prep (web consoles)

Do these first — you need the values for `terraform.tfvars`.

#### 1.1 Cloudflare: domain + API token

1. **Add your domain to Cloudflare** (if not already)
   - [dash.cloudflare.com](https://dash.cloudflare.com) → Add a site → enter your domain
   - Update your domain registrar's nameservers to the ones Cloudflare gives you
   - Wait for DNS propagation (~minutes to hours)
2. **Note your Account ID and Zone ID**
   - Dashboard → your domain → Overview → right sidebar
3. **Create an API token**
   - [dash.cloudflare.com/profile/api-tokens](https://dash.cloudflare.com/profile/api-tokens)
   - Create a **Custom token** with permissions: **Account → Cloudflare Pages → Edit** and **Zone → DNS → Edit**

#### 1.2 GitHub: Personal Access Token

1. Go to [github.com/settings/tokens](https://github.com/settings/tokens)
2. Create a **Fine-grained token** scoped to your repo
3. Under **Repository permissions**, enable: **Secrets** (read/write), **Actions** (read/write), **Metadata** (read)
   - Note: "Secrets" here means Actions secrets — do **not** confuse with "Codespace secrets" which is a different permission

#### 1.3 Google Cloud: project + OAuth credentials

1. **Create a GCP project** at [console.cloud.google.com](https://console.cloud.google.com)
   - Link a billing account (free tier covers small projects)
   - Note the **Project ID** (shown on the project dashboard, may have numbers appended)
2. **Configure the OAuth consent screen**
   - Go to APIs & Services → OAuth consent screen
   - Set app name, support email, etc.
3. **Create an OAuth 2.0 Client ID** (Web application)
   - Go to [console.cloud.google.com/apis/credentials](https://console.cloud.google.com/apis/credentials)
   - For now, add only localhost redirect URIs:
     - `http://localhost:8080/api/auth/google/callback`
   - Note the **Client ID** and **Client Secret**

#### 1.4 Neon: database

1. Create a database at [neon.tech](https://neon.tech)
2. Note the **connection string** (format: `postgresql://user:pass@host/db?sslmode=require`)

#### 1.5 GitHub: create your repository

1. Create a new (private) GitHub repo
2. Note the **owner/repo** name (e.g. `yourname/myproject`)

---

### 2. Configure

```bash
cd tofu/
cp terraform.tfvars.example terraform.tfvars
```

Open `terraform.tfvars` and fill in all values. Everything you need comes from step 1.

> **Note:** `project_name` must be **lowercase** with dashes only (Cloudflare Pages requirement). It's used for naming resources across all providers.

> ⚠️ **Never commit `terraform.tfvars`** — it contains secrets. It's already in `.gitignore`.

---

### 3. Authenticate gcloud

```bash
gcloud auth application-default login
```

This gives the terminal and therefore OpenTofu access to create GCP resources.

---

### 4. Apply infrastructure

```bash
cd tofu/
tofu init
tofu plan     # Review what will be created
tofu apply    # Create everything
```

This creates (inside your existing GCP project):
- APIs enabled (Cloud Run, Artifact Registry, Secret Manager)
- Artifact Registry Docker repository
- Cloud Run service (skeleton — CI deploys the actual image)
- Secrets in Secret Manager (no trailing newlines!)
- GitHub Actions service account + IAM roles
- Cloudflare Pages project + DNS records
- **All** GitHub repository secrets (auto-populated, including `CLOUD_RUN_URL`)

After apply, run `tofu output cloud_run_url` to see the backend URL.

---

### 5. Deploy

Push your code to trigger both workflows:

```bash
git add .
git commit -m "Initial deploy"
git push origin main
```

Both workflows read all configuration from GitHub secrets (set by Tofu). No placeholders or manual URL wiring needed.

- **Backend** (`server/**` changes): builds Docker image, pushes to Artifact Registry, deploys to Cloud Run, sets OAuth redirect URLs
- **Frontend** (`lib/**`, `web/**`, `pubspec.*` changes): builds Flutter web with the Cloud Run API URL baked in, deploys to Cloudflare Pages

Use `workflow_dispatch` (manual trigger) if path filters don't match on the first push.

---

### 6. Update Google OAuth redirect URIs
//Todo: verify this step

After the first backend deploy, add these redirect URIs in [Google Cloud Console → Credentials](https://console.cloud.google.com/apis/credentials):

**Authorized redirect URIs:**
- `<CLOUD_RUN_URL>/api/auth/google/callback`

(Get the URL from `tofu output cloud_run_url`)

**Authorized JavaScript origins:**
- `https://yourdomain.com`

---

### 7. Verify

1. `<CLOUD_RUN_URL>/health` → `{"status": "healthy"}`
2. `https://yourdomain.com` → your app loads
3. Admin login works
4. Google Calendar OAuth works

---

## Gotchas (lessons learned)

1. **Secrets: never use `echo` piped to gcloud** — `echo` adds trailing newlines that silently break authentication. OpenTofu's `google_secret_manager_secret_version` handles this correctly.

2. **No custom domain for the API** — Cloud Run domain mapping requires Google to provision a certificate and verify domain ownership. Using the `*.run.app` URL directly is simpler and works perfectly (users never see the API URL).

3. **Cloudflare Pages project auto-creation** — the `wrangler pages project create` command in the workflow is idempotent. OpenTofu also creates it, so the workflow `create` is just a safety net.

4. **Cloud Run free tier** — 2M requests/month, 360K GB-seconds, 180K vCPU-seconds. More than enough for personal projects.

5. **GitHub Actions path filters** — workflows only trigger when relevant files change. Use `workflow_dispatch` (manual trigger) if the first push doesn't trigger both.

6. **`GITHUB_TOKEN` cannot write repository secrets** — the built-in Actions token never has permission to manage secrets, even with elevated permissions. That's why `CLOUD_RUN_URL` is set by Tofu (which uses your PAT) rather than by the workflow.

7. **Cloud Run service managed as skeleton in Tofu** — Tofu creates the service (so the URL is known upfront), but `lifecycle { ignore_changes = [template] }` lets GitHub Actions manage the actual image, env vars, and scaling config on each deploy.