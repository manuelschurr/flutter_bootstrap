# Infrastructure Bootstrap Template

Deploy a **Flutter web frontend** (Cloudflare Pages) + **Dart backend** (GCP Cloud Run) with automated CI/CD via GitHub Actions, managed by OpenTofu.

## Architecture

```
 ┌──────────────┐     ┌─────────────────┐     ┌──────────────┐
 │  Cloudflare   │     │  Google Cloud    │     │    Neon       │
 │  Pages        │────▶│  Run             │────▶│  PostgreSQL   │
 │  (Frontend)   │     │  (Backend API)   │     │  (Database)   │
 │  domain.com   │     │  *.run.app       │     │  *.neon.tech  │
 └──────────────┘     └─────────────────┘     └──────────────┘
        ▲                      ▲
        │                      │
        └──── GitHub Actions ──┘
              (CI/CD on push to main)
```

## How to use this template

In a new project (empty directory), use `git clone https://github.com/manuelschurr/flutter_bootstrap.git . --depth 1` to copy the contents of this repository into your new project. ` && rm -rf .git` removes the git repository so you can initialize a new repo.

```
infrastructure/
├── .github/workflows/          ← copy to your project root
│   ├── deploy-frontend.yml
│   └── deploy-backend.yml
├── tofu/                       ← stays as-is, run `tofu` from here
│   ├── main.tf
│   ├── variables.tf
│   ├── terraform.tfvars.example
│   ├── gcp.tf
│   ├── iam.tf
│   ├── cloudflare.tf
│   ├── github.tf
│   ├── outputs.tf
│   └── .gitignore
└── README.md                   ← this file (reference)
```

After copying, your project should look like:

```
my-project/
├── .github/workflows/
│   ├── deploy-frontend.yml     ← GitHub Actions picks these up
│   └── deploy-backend.yml
├── tofu/
│   ├── *.tf
│   └── terraform.tfvars        ← your filled-in config (gitignored)
├── lib/                        ← Flutter frontend
├── server/                     ← Dart backend + Dockerfile
└── ...
```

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
   - Use template **"Edit Cloudflare Workers"** (covers Pages + DNS)

#### 1.2 GitHub: Personal Access Token

1. Go to [github.com/settings/tokens](https://github.com/settings/tokens)
2. Create a **Fine-grained token** scoped to your repo
3. Permissions needed: **Secrets** (read/write), **Actions** (read/write), **Metadata** (read)

#### 1.3 Google Cloud: billing account

1. Go to [console.cloud.google.com/billing](https://console.cloud.google.com/billing)
2. Create a billing account if you don't have one (free tier covers small projects)
3. Note the **Billing Account ID** (format: `XXXXXX-XXXXXX-XXXXXX`)

#### 1.4 Google Cloud: OAuth credentials

1. Go to [console.cloud.google.com/apis/credentials](https://console.cloud.google.com/apis/credentials)
   - You may need to create the GCP project first via `tofu apply`, then come back here
2. Create an **OAuth 2.0 Client ID** (Web application)
3. For now, add only localhost redirect URIs:
   - `http://localhost:8080/api/calendar/google/callback`
   - `http://localhost:8080/api/auth/google/callback`
4. **Enable the Google Calendar API**: [console.cloud.google.com/apis/library/calendar-json.googleapis.com](https://console.cloud.google.com/apis/library/calendar-json.googleapis.com)
5. Note the **Client ID** and **Client Secret**

#### 1.5 Neon: database

1. Create a database at [neon.tech](https://neon.tech)
2. Note the **connection string** (format: `postgresql://user:pass@host/db?sslmode=require`)

#### 1.6 GitHub: create your repository

1. Create a new (private) GitHub repo
2. Note the **owner/repo** name (e.g. `yourname/myproject`)

---

### 2. Configure

```bash
cd tofu/
cp terraform.tfvars.example terraform.tfvars
```

Open `terraform.tfvars` and fill in all values. Everything you need comes from step 1.

> ⚠️ **Never commit `terraform.tfvars`** — it contains secrets. It's already in `.gitignore`.

---

### 3. Authenticate gcloud

```bash
gcloud auth application-default login
```

This gives OpenTofu access to create GCP resources.

---

### 4. Apply infrastructure

```bash
cd tofu/
tofu init
tofu plan     # Review what will be created
tofu apply    # Create everything
```

This creates:
- ✅ GCP project with billing
- ✅ APIs enabled (Cloud Run, Artifact Registry, Secret Manager)
- ✅ Artifact Registry Docker repository
- ✅ Secrets in Secret Manager (no trailing newlines!)
- ✅ GitHub Actions service account + IAM roles
- ✅ Cloudflare Pages project + DNS records
- ✅ GitHub repository secrets (auto-populated)

---

### 5. Fill in workflow placeholders

Run `tofu output workflow_placeholders` to get most values, then search-and-replace in both `.github/workflows/*.yml` files:

| Placeholder | Source | Example |
|---|---|---|
| `__GCP_PROJECT_ID__` | `tofu output` | `calfred` |
| `__GCP_REGION__` | `tofu output` | `europe-west1` |
| `__SERVICE_NAME__` | `tofu output` | `calfred-api` |
| `__AR_REPO__` | `tofu output` | `calfred` |
| `__PROJECT_NAME__` | `tofu output` | `calfred` |
| `__FRONTEND_DOMAIN__` | `tofu output` | `https://calfred.de` |
| `__ADMIN_EMAIL__` | `tofu output` | `you@gmail.com` |
| `__CLOUD_RUN_URL__` | After first backend deploy (step 7) | `https://myapp-api-xxx-ew.a.run.app` |

Fill in everything except `__CLOUD_RUN_URL__` for now.

---

### 6. First deploy (backend first)

Push your code to trigger the backend workflow:

```bash
git add .
git commit -m "Initial deploy"
git push origin main
```

After the backend workflow completes, get the Cloud Run URL:

```bash
gcloud run services describe <SERVICE_NAME> --region=<GCP_REGION> --format="value(status.url)"
```

---

### 7. Update Cloud Run URL + redeploy frontend

Replace `__CLOUD_RUN_URL__` in **both** workflow files with the URL from step 6. Then push again:

```bash
git add .github/workflows/
git commit -m "Set Cloud Run URL"
git push origin main
```

This triggers the frontend rebuild with the correct API URL.

---

### 8. Update Google OAuth redirect URIs

Add these redirect URIs in [Google Cloud Console → Credentials](https://console.cloud.google.com/apis/credentials):

**Authorized redirect URIs:**
- `https://<CLOUD_RUN_URL>/api/calendar/google/callback`
- `https://<CLOUD_RUN_URL>/api/auth/google/callback`

**Authorized JavaScript origins:**
- `https://yourdomain.com`

---

### 9. Verify

1. `https://<CLOUD_RUN_URL>/health` → `{"status": "ok"}`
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

---

## File reference

```
.github/workflows/
├── deploy-frontend.yml    Flutter web → Cloudflare Pages
└── deploy-backend.yml     Dart server → Cloud Run

tofu/
├── main.tf                Providers (GCP, Cloudflare, GitHub)
├── variables.tf           All input variables
├── terraform.tfvars.example  The one file you fill in
├── gcp.tf                 Project, APIs, Artifact Registry, Secrets
├── iam.tf                 Service account + IAM bindings
├── cloudflare.tf          Pages project + DNS
├── github.tf              GitHub Actions secrets
├── outputs.tf             Values & workflow placeholder helper
└── .gitignore             Excludes tfvars + state files
```
