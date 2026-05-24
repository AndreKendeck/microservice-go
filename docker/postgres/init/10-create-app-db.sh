#!/usr/bin/env sh
set -eu

if [ -z "${PG_USER:-}" ] || [ -z "${PG_PASSWORD:-}" ] || [ -z "${PG_DB_NAME:-}" ]; then
  echo "PG_USER, PG_PASSWORD, and PG_DB_NAME must be set."
  exit 1
fi

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  --set=app_user="$PG_USER" \
  --set=app_password="$PG_PASSWORD" \
  --set=app_db="$PG_DB_NAME" <<'SQL'
SELECT format('CREATE USER %I WITH PASSWORD %L', :'app_user', :'app_password')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :'app_user')
\gexec

SELECT format('ALTER USER %I WITH PASSWORD %L', :'app_user', :'app_password')
WHERE EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :'app_user')
\gexec

SELECT format('CREATE DATABASE %I OWNER %I', :'app_db', :'app_user')
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = :'app_db')
\gexec

GRANT ALL PRIVILEGES ON DATABASE :"app_db" TO :"app_user";
SQL
