# BambooTrace

BambooTrace tracks bamboo from a farmer’s batch to an artisan’s finished product. Farmers, artisans, and customers can follow orders and verify handovers with a one-time password (OTP).

**[Open BambooTrace ↗](https://bambootrace.indiasouthcentral.cloudapp.azure.com/)** · [Quick start](#quick-start) · [API reference](#api-reference) · [Testing](#testing) · [Azure deployment](DEPLOYMENT.md)

## How it works

| Role | What you can do |
| --- | --- |
| Farmer | List bamboo batches, update availability, and manage material orders from artisans. |
| Artisan | Source bamboo, link products to batches, and respond to custom requests. |
| Customer | Browse products, request custom work, and track orders through handover. |

For example, a farmer lists a batch of bamboo. An artisan orders material from that batch and links it to a new product listing. A customer can then follow the product’s history and confirm receipt with an OTP.

## Quick start

Use **Git** and **Docker Compose v2** to run the full stack locally. The commands below start from a new checkout and use PowerShell.

### 1. Clone the repository

```powershell
git clone https://github.com/hemhalatha/Bamboo_Trace.git
cd Bamboo_Trace
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
```

If you already have a checkout, keep your existing `.env` and review the settings below.

### 2. Configure local services

Edit the root `.env` before the first build. Keep the default database name and user for the example below.

| Variable | Local value |
| --- | --- |
| `API_BASE_URL` | `/api` so the browser sends requests through Nginx |
| `POSTGRES_PASSWORD` | A unique password for the local database |
| `DATABASE_URL` | `postgresql://bambootrace:<encoded-password>@db:5432/bambootrace` |
| `JWT_SECRET_KEY` | A separate random secret of at least 32 characters |
| `ALLOWED_ORIGINS` | `http://localhost:8080` |
| `APP_ENV` | `development` |
| `RUN_DB_STARTUP_TASKS` | `true` for local schema setup |

Replace `<encoded-password>` with the URL-encoded form of `POSTGRES_PASSWORD`. Keep the raw password in `POSTGRES_PASSWORD`. Never commit populated environment files.

### 3. Start and verify

```powershell
docker compose config --quiet
docker compose up --build -d
docker compose ps
```

| Service | Local address | What to expect |
| --- | --- | --- |
| Flutter web | [localhost:8080](http://localhost:8080/) | Sign-in screen |
| Readiness | [localhost:8080/api/ready](http://localhost:8080/api/ready) | `{"status":"OK"}` when FastAPI can query the users table |
| FastAPI | [localhost:8000/docs](http://localhost:8000/docs) | Interactive API documentation |
| PostgreSQL | `localhost:5432` | Database connection from the host |

If startup fails, run `docker compose logs --tail=100 backend db`. After changing `API_BASE_URL`, rebuild the web app with `docker compose up -d --build frontend`.

Stop the stack with `docker compose down`. Docker retains the `postgres-data` and `backend-uploads` volumes.

> [!WARNING]
> Adding `-v` to `docker compose down` deletes the named volumes, including database records and uploaded files. Back up both before any reset.

## Architecture

```mermaid
flowchart LR
    Client[Browser] --> Proxy[Nginx]
    Proxy -->|/| Web[Flutter web]
    Proxy -->|/api/| API[FastAPI + Uvicorn]
    API -->|SQLAlchemy| DB[(PostgreSQL 16)]
    API --> Files[Upload volume]
```

The browser uses the same origin for the app and API. Nginx strips the `/api` prefix before forwarding requests to FastAPI. For example, `/api/ready` reaches FastAPI’s `/ready` handler.

| Component | Where to look |
| --- | --- |
| Flutter and Dart | [App entry point](frontend/lib/main.dart) · [Screens](frontend/lib/screens/) · [API client](frontend/lib/services/api_service.dart) · [URL configuration](frontend/lib/config/app_config.dart) |
| FastAPI and Python | [Application](backend/app/main.py) · [Routes](backend/app/routers/) · [Request and response schemas](backend/app/schemas.py) |
| Data and configuration | [Models](backend/app/models.py) · [Database](backend/app/core/database.py) · [Settings](backend/app/core/config.py) |
| Infrastructure | [Local Compose](docker-compose.yml) · [Azure Compose](docker-compose.azure.yml) · [Terraform](terraform/main.tf) · [Deployment script](scripts/deploy.sh) |

## API reference

Use the paths below when calling FastAPI directly. Add `/api` when calling through Nginx. Protected requests require the header `Authorization: Bearer <token>`.

| Purpose | Routes |
| --- | --- |
| Liveness and database readiness | `GET /health`, `GET /ready` |
| Accounts and sessions | `POST /auth/signup`, `POST /auth/login`, `GET /auth/me`, `POST /auth/logout` |
| Bamboo batches and product listings | `/batches`, `/projects`, `/projects/catalog` |
| Orders, requests, and handovers | `/orders`, `/order-requests`, `/custom-order-requests` |
| Profiles and activity | `/users`, `/dashboard`, `/notifications` |
| Images | `POST /uploads/images`, `GET /static/uploads/{filename}` |

See the [local API documentation](http://localhost:8000/docs) for request bodies, response schemas, and available operations.

When creating a batch with `POST /batches`, omit `batchId`. The server generates a display code such as `BT-A13D4F082C91` and ignores codes submitted by older clients. Use the full `id` from the response when linking orders to a batch.

## Development without Docker

Use this setup for hot reload. Install Python 3.12, PostgreSQL 16, and a Flutter SDK with Dart 3.8 or later in the 3.x series. Start each terminal at the repository root.

### Backend

Create a local PostgreSQL database and user. In the first PowerShell terminal, prepare the Python environment.

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
```

In `backend/.env`, set `DATABASE_URL` to your local database using `localhost` as the host. Set a private `JWT_SECRET_KEY`, use `APP_ENV=development`, and enable `RUN_DB_STARTUP_TASKS=true`.

```powershell
python -m uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

### Frontend

In a second PowerShell terminal, launch Flutter in Chrome with the local API URL.

```powershell
cd frontend
flutter pub get
flutter run -d chrome --web-port=8080 --dart-define=API_BASE_URL=http://localhost:8000
```

## Testing

Run backend checks from `backend/` with the virtual environment active and a development configuration.

```powershell
python -m pip install pytest httpx
python -m pytest -q
```

Run frontend checks from `frontend/`.

```powershell
flutter analyze
flutter test
flutter build web --release --dart-define=API_BASE_URL=/api
```

Run deployment checks from the repository root.

```powershell
python -m unittest discover -s scripts
terraform -chdir=terraform init -backend=false
terraform -chdir=terraform validate
```

## Azure deployment

The [deployment guide](DEPLOYMENT.md) covers SSH access, backups, low-memory builds, Terraform, and rollback on an existing Azure VM. Each apply deploys the latest pushed `main` revision and recreates the three containers. Plan for a brief interruption.

- Use the [HTTPS hostname](https://bambootrace.indiasouthcentral.cloudapp.azure.com/) because the certificate covers the DNS name only.
- Configure one HTTPS origin and leave `ALLOWED_ORIGIN_REGEX` empty. Production requires `RUN_DB_STARTUP_TASKS=false`.
- Check [API liveness](https://bambootrace.indiasouthcentral.cloudapp.azure.com/api/health) and [database readiness](https://bambootrace.indiasouthcentral.cloudapp.azure.com/api/ready) after deployment.
