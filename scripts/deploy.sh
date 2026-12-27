#!/usr/bin/env bash
# Deploy the current checkout. Terraform handles the Git update.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
test -f .env || { echo "Missing VM .env. See DEPLOYMENT.md." >&2; exit 1; }

compose() {
    docker compose --env-file .env -f docker-compose.azure.yml "$@"
}

# Keep config (including secrets) off stdout. Refuse an accidental change
# from managed PostgreSQL or a mismatched password before replacing services.
compose config --format json | python3 scripts/check_azure_config.py
# Small VMs can use a locally compiled Flutter release for this exact commit.
artifact="$HOME/bambootrace-releases/$(git rev-parse HEAD).tar.gz"
if [[ -f "$artifact" ]]; then
    (cd "$(dirname "$artifact")" && sha256sum -c "$(basename "$artifact").sha256")
    stage=$(mktemp -d)
    trap 'rm -rf -- "$stage"' EXIT
    tar -xzf "$artifact" -C "$stage" --no-same-owner
    test -s "$stage/web/main.dart.js"
    cp frontend/nginx.conf frontend/version_web.sh "$stage/"
    image=$(compose config --format json | python3 -c 'import json,sys; print(json.load(sys.stdin)["services"]["frontend"]["image"])')
    docker build -f frontend/Dockerfile.release -t "$image" "$stage"
    compose build backend
else
    compose build backend frontend
fi
compose up -d --no-recreate --wait --wait-timeout 120 db

# Check credentials and the existing schema before taking the old API offline.
# Only an empty database receives the application's initial tables.
compose run --rm --no-deps -T backend python - <<'PY'
from sqlalchemy import inspect
from pydantic import ValidationError

try:
    from app.main import Base, engine
except ValidationError:
    raise SystemExit("Invalid backend configuration. Check production settings.") from None

with engine.begin() as connection:
    tables = set(inspect(connection).get_table_names())
    if not tables:
        Base.metadata.create_all(bind=connection)
    elif not set(Base.metadata.tables).issubset(tables):
        raise SystemExit("Incomplete database schema. Review migrations before deploying.")
    connection.exec_driver_sql("SELECT id FROM users LIMIT 0")
PY

# Compose stops and replaces the old containers while reusing named volumes.
compose up -d --no-build --force-recreate --wait --wait-timeout 240 db backend frontend

probe() {
    curl --fail --silent --show-error --max-time 10 "$1" | grep -F "$2" >/dev/null
}
probe http://127.0.0.1:8080/ 'src="flutter_bootstrap.'
probe http://127.0.0.1:8080/api/ready '"status":"OK"'
probe http://127.0.0.1:8000/ready '"status":"OK"'
echo "BambooTrace frontend, API and PostgreSQL are ready."
