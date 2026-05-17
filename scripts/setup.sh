#!/usr/bin/env bash
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo -e "${CYAN}"
echo "  Microservice Setup"
echo "===================="
echo -e "${NC}"

if [[ -f "$ROOT_DIR/.env" ]]; then
  echo -e "${YELLOW}Warning: .env already exists. Overwrite? (y/N)${NC}"
  read -r OVERWRITE
  if [[ "$OVERWRITE" != "y" && "$OVERWRITE" != "Y" ]]; then
    echo "Aborted."
    exit 0
  fi
fi

read -rp "Microservice name (e.g. user-service): " SERVICE_NAME

if [[ -z "$SERVICE_NAME" ]]; then
  echo -e "${RED}Service name cannot be empty.${NC}"
  exit 1
fi

# -- Port helpers -------------------------------------------------------------

port_in_use() {
  nc -z localhost "$1" 2>/dev/null
}

next_available_port() {
  local port=$1
  while port_in_use "$port"; do
    port=$((port + 1))
  done
  echo "$port"
}

# -- Find available host ports ------------------------------------------------

echo ""
echo -e "${YELLOW}Checking available ports...${NC}"

APP_PORT=$(next_available_port 3000)
PG_HOST_PORT=$(next_available_port 5432)
MINIO_API_PORT=$(next_available_port 9000)
MINIO_CONSOLE_PORT=$(next_available_port 9001)
TRAEFIK_HTTP_PORT=$(next_available_port 80)
TRAEFIK_HTTPS_PORT=$(next_available_port 443)
TRAEFIK_DASHBOARD_PORT=$(next_available_port 8080)

printf "  %-24s %s\n" "App:"               "$APP_PORT"
printf "  %-24s %s\n" "PostgreSQL:"         "$PG_HOST_PORT"
printf "  %-24s %s\n" "MinIO API:"          "$MINIO_API_PORT"
printf "  %-24s %s\n" "MinIO Console:"      "$MINIO_CONSOLE_PORT"
printf "  %-24s %s\n" "Traefik HTTP:"       "$TRAEFIK_HTTP_PORT"
printf "  %-24s %s\n" "Traefik HTTPS:"      "$TRAEFIK_HTTPS_PORT"
printf "  %-24s %s\n" "Traefik Dashboard:"  "$TRAEFIK_DASHBOARD_PORT"

# -- Credentials --------------------------------------------------------------

DB_IDENTIFIER=$(echo "$SERVICE_NAME" | tr '-' '_' | tr '[:upper:]' '[:lower:]')
PG_USER="${DB_IDENTIFIER}_user"
PG_DB_NAME="${DB_IDENTIFIER}_db"
PG_PASSWORD=$(openssl rand -base64 48 | tr -dc 'a-zA-Z0-9' | head -c 40)
MINIO_ACCESS_KEY=$(openssl rand -base64 24 | tr -dc 'a-zA-Z0-9' | head -c 20)
MINIO_SECRET_KEY=$(openssl rand -base64 48 | tr -dc 'a-zA-Z0-9' | head -c 40)

# -- Write .env ---------------------------------------------------------------

echo ""
echo -e "${YELLOW}Writing .env...${NC}"

cat > "$ROOT_DIR/.env" <<EOF
SERVICE_NAME="${SERVICE_NAME}"

# Ports (host-mapped, auto-assigned to avoid conflicts)
APP_PORT=${APP_PORT}
PG_HOST_PORT=${PG_HOST_PORT}
MINIO_API_PORT=${MINIO_API_PORT}
MINIO_CONSOLE_PORT=${MINIO_CONSOLE_PORT}
TRAEFIK_HTTP_PORT=${TRAEFIK_HTTP_PORT}
TRAEFIK_HTTPS_PORT=${TRAEFIK_HTTPS_PORT}
TRAEFIK_DASHBOARD_PORT=${TRAEFIK_DASHBOARD_PORT}

# PostgreSQL
PG_HOST=postgres
PG_PORT=5432
PG_USER=${PG_USER}
PG_PASSWORD=${PG_PASSWORD}
PG_DB_NAME=${PG_DB_NAME}

# MinIO (object storage)
OBJECT_STORE_ENDPOINT=minio:9000
OBJECT_STORE_USE_SSL=false
OBJECT_STORE_BUCKET=${SERVICE_NAME}
OBJECT_STORE_REGION=us-east-1
OBJECT_STORE_ACCESS_KEY=${MINIO_ACCESS_KEY}
OBJECT_STORE_SECRET_KEY=${MINIO_SECRET_KEY}
EOF

echo -e "${GREEN}.env created${NC}"

# -- TLS certificate ----------------------------------------------------------

echo ""
echo -e "${YELLOW}Generating self-signed certificate...${NC}"

mkdir -p "$ROOT_DIR/certs"

openssl req -x509 -newkey rsa:4096 \
  -keyout "$ROOT_DIR/certs/local.key" \
  -out "$ROOT_DIR/certs/local.crt" \
  -days 365 -nodes -quiet \
  -subj "/CN=${SERVICE_NAME}.localhost" \
  -addext "subjectAltName=DNS:${SERVICE_NAME}.localhost,DNS:minio.localhost,DNS:localhost"

echo -e "${GREEN}Certificate generated (certs/local.crt, certs/local.key)${NC}"

# -- Summary ------------------------------------------------------------------

echo ""
echo -e "${GREEN}Setup complete!${NC}"
echo ""
echo -e "  Service    : ${CYAN}${SERVICE_NAME}${NC}"
echo -e "  DB user    : ${CYAN}${PG_USER}${NC}"
echo -e "  DB name    : ${CYAN}${PG_DB_NAME}${NC}"
echo -e "  DB password: ${CYAN}${PG_PASSWORD}${NC}"
echo ""
echo -e "Run ${CYAN}make up${NC} to start the services."
