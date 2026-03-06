# CLAUDE.md

## Project Overview

Flutter Bootstrap is a full-stack single-admin application template using Flutter (frontend) and Dart Shelf (backend), with infrastructure-as-code via OpenTofu. It deploys to Cloudflare Pages (frontend) and Google Cloud Run (backend) with Neon PostgreSQL as the database.

## Repository Structure

```
├── lib/                        # Flutter frontend
│   ├── main.dart               # App entry point
│   ├── screens/                # UI pages (login_page.dart)
│   └── services/               # API clients (api_service.dart)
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
# Install dependencies
flutter pub get

# Run locally (web)
flutter run -d chrome

# Build for production
flutter build web --release --dart-define=API_BASE_URL=<backend-url>

# Run tests
flutter test

# Analyze code
flutter analyze
```

### Backend (Dart server)

```bash
# Install dependencies
cd server && dart pub get

# Run locally
dart run bin/server.dart

# Build AOT executable
dart compile exe bin/server.dart -o bin/server

# Build Docker image
cd server && docker build -t server .
```

### Infrastructure (OpenTofu)

```bash
cd tofu
tofu init
tofu plan
tofu apply
```

## Key Architecture Details

- **State management**: Simple `StatefulWidget` + `setState` (no Provider/Riverpod/Bloc)
- **Backend framework**: Shelf + shelf_router with composable middleware pipeline
- **Auth flow**: Google OAuth → in-memory token store with 24h expiry (single-admin only)
- **API pattern**: REST endpoints under `/api/auth/*` and `/api/db/*`
- **Token storage**: Browser `localStorage` via `dart:web`
- **CORS**: Middleware whitelists `ALLOWED_ORIGIN` environment variable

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

- **File naming**: snake_case (`login_page.dart`, `auth_routes.dart`)
- **Variables/methods**: camelCase, private prefixed with `_`
- **Linting**: `package:flutter_lints/flutter.yaml` (no custom overrides)
- **Dart SDK**: Frontend requires ^3.10.7, backend requires ^3.10.0
- **Logging**: Console prints with `[AUTH]` and `[DB]` prefixes on backend
- **Error handling**: Query parameter-based error messages for OAuth flow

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
