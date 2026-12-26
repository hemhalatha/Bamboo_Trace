"""Validate resolved Compose settings without displaying credentials."""

import json
import sys
from urllib.parse import unquote, urlsplit


def check_database(url: str, password: str) -> None:
    target = urlsplit(url)
    if (
        target.scheme not in {"postgresql", "postgresql+psycopg2"}
        or target.hostname != "db"
        or target.port not in {None, 5432}
        or target.path != "/bambootrace"
        or target.username != "bambootrace_user"
        or not password
        or unquote(target.password or "") != password
        or target.query not in {"", "sslmode=disable"}
        or target.fragment
    ):
        raise ValueError("Invalid database target")


if __name__ == "__main__":
    try:
        services = json.load(sys.stdin)["services"]
        check_database(
            services["backend"]["environment"]["DATABASE_URL"],
            services["db"]["environment"]["POSTGRES_PASSWORD"],
        )
    except (KeyError, TypeError, ValueError):
        sys.exit("Expected matching credentials for Compose PostgreSQL. See DEPLOYMENT.md.")
