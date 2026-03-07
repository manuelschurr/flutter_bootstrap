# CLAUDE.md

## Project Overview

Flutter Bootstrap is a full-stack single-admin application template using Flutter (frontend) and Dart Shelf (backend), with infrastructure-as-code via OpenTofu. It deploys to Cloudflare Pages (frontend) and Google Cloud Run (backend) with Neon PostgreSQL as the database.

## Repository Structure

```
├── lib/                        # Flutter frontend
│   ├── main.dart               # App entry point
│   ├── providers/              # State management (auth_provider.dart)
│   ├── screens/                # UI pages (auth_page.dart, main_page.dart)
│   └── services/               # API clients (auth_service.dart)
├── server/                     # Dart backend (Shelf framework)
│   ├── bin/server.dart         # Server entry point (port 8080)
│   ├── lib/
│   │   ├── middleware/         # Auth middleware (JWT/token validation)
│   │   └── routes/            # auth_routes.dart, db_routes.dart
│   ├── Dockerfile             # Multi-stage AOT build → scratch image
│   └── pubspec.yaml           # Server dependencies
├── tofu/                       # OpenTofu IaC (GCP, Cloudflare, GitHub)
├── web/                        # Flutter web shell (index.html, PWA)
├── android/                    # Android native config
├── .github/workflows/          # CI/CD pipelines
│   ├── deploy-frontend.yml    # Flutter → Cloudflare Pages
│   └── deploy-backend.yml     # Dart server → Cloud Run
├── pubspec.yaml               # Flutter dependencies
└── analysis_options.yaml      # Linting (flutter_lints)
```

## Development Commands

### Frontend (Flutter)

```bash
flutter pub get                  # install dependencies
flutter run -d chrome            # run locally (web)
flutter test                     # run all tests
flutter analyze                  # lint
flutter build web --release --dart-define=API_BASE_URL=<backend-url>  # production build
```

### Backend (Dart server)

```bash
cd server
dart pub get                     # install dependencies
dart run bin/server.dart         # run locally (port 8080)
dart compile exe bin/server.dart -o bin/server  # AOT build
docker build -t server .         # Docker image
```

### Infrastructure (OpenTofu)

```bash
cd tofu && tofu init && tofu plan && tofu apply
```

## Key Architecture Details

- **State management**: `AuthProvider` (ChangeNotifier via Provider)
- **Service architecture**: Singleton pattern — `AuthService.instance`
- **Token storage**: `SharedPreferences` (cross-platform)
- **Theme**: Material 3 with blue color scheme
- **Backend framework**: Shelf + shelf_router with composable middleware pipeline
- **Auth flow**: Google OAuth → in-memory token store with 24h expiry (single-admin only)
- **API pattern**: REST endpoints under `/api/auth/*` and `/api/db/*`
- **CORS**: Middleware whitelists `ALLOWED_ORIGIN` environment variable

### Frontend request flow

`AuthProvider` (ChangeNotifier via Provider) drives the UI. It delegates to `AuthService.instance` (singleton). It reads `API_BASE_URL` via `String.fromEnvironment`, which is injected at build time with `--dart-define=API_BASE_URL=...`. Default is `http://localhost:8080`.

### OAuth flow (server-side redirect)

No client-side routing library. The entire auth flow uses server redirects and URL query parameters:

1. Frontend calls `launchUrl()` to `GET /api/auth/google/connect`
2. Server redirects to Google consent screen
3. Google redirects to `GET /api/auth/google/callback`
4. Server verifies the user's email matches `ADMIN_EMAIL`, generates a session token, stores it in an in-memory `Map<String, DateTime>` with 24h expiry
5. Server redirects to `$FRONTEND_URL?auth_token=<token>`
6. `main.dart` reads `Uri.base.queryParameters['auth_token']` on startup and persists it via `SharedPreferences`

Errors are passed as `?auth_error=<code>` query params.

### Backend API Routes

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/health` | No | Health check |
| GET | `/api/auth/google/connect` | No | Start OAuth flow |
| GET | `/api/auth/google/callback` | No | OAuth callback |
| POST | `/api/auth/logout` | Yes | Logout |
| GET | `/api/auth/verify` | Yes | Verify token |
| GET | `/api/db/status` | Yes | DB connectivity check |

### Environment Variables (Backend)

- `ALLOWED_ORIGIN` - Frontend URL for CORS
- `FRONTEND_URL` - Frontend URL for OAuth redirects
- `ADMIN_EMAIL` - Single admin's Google email
- `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` - OAuth credentials
- `GOOGLE_AUTH_REDIRECT_URI` - OAuth callback URL
- `DATABASE_URL` - Neon PostgreSQL connection string
- `PORT` - Server port (default 8080)

## Code Conventions

- **File naming**: snake_case (`auth_page.dart`, `auth_routes.dart`)
- **Variables/methods**: camelCase, private prefixed with `_`
- **Linting**: `package:flutter_lints/flutter.yaml` (no custom overrides)
- **Dart SDK**: Frontend requires ^3.10.7, backend requires ^3.10.0
- **Logging**: Console prints with `[AUTH]` and `[DB]` prefixes on backend
- **Error handling**: Query parameter-based error messages for OAuth flow
- **Services**: Singleton pattern (`AuthService.instance`)

## CI/CD

Both workflows trigger on push to `main` with path filters:

- **Frontend**: Changes to `lib/**`, `web/**`, `pubspec.*` → builds Flutter web → deploys to Cloudflare Pages
- **Backend**: Changes to `server/**` → builds Docker image (AOT) → pushes to Artifact Registry → deploys to Cloud Run (256Mi, 0-2 instances)

Both support `workflow_dispatch` for manual triggers.

## Known Limitations

- In-memory token store resets on Cloud Run container restarts
- Single-admin only (one email check, no multi-user DB schema)
- No client-side routing library (single-page login flow)
- No test suite for the backend server
