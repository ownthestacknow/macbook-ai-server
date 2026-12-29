#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "=== OwnTheStackNow: Self-Hosted AI Server Pre-Flight ==="
uname -srm
df -h / | awk 'NR==1 || NR==2'

if ! command -v docker >/dev/null 2>&1; then
  echo "ERROR: docker CLI not found. Install OrbStack (macOS) or Docker Engine (Linux) first."
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  echo "ERROR: Docker daemon is not running. Launch OrbStack or Docker and re-run."
  exit 1
fi

if [ ! -f .env ]; then
  if ! command -v openssl >/dev/null 2>&1; then
    echo "ERROR: openssl is required to generate random secrets. Install openssl or create .env manually."
    exit 1
  fi
  echo "Creating .env from .env.example with cryptographically random secrets..."
  cp .env.example .env
  ENC_KEY=$(openssl rand -hex 32)
  PG_PASS=$(openssl rand -hex 24)

  # Cross-platform safe replacement (works on macOS BSD and GNU/Linux)
  TMP_ENV=$(mktemp)
  sed \
    -e "s|REPLACE_WITH_OPENSSL_RAND_HEX_32|${ENC_KEY}|g" \
    -e "s|REPLACE_WITH_STRONG_PASSWORD|${PG_PASS}|g" \
    .env > "${TMP_ENV}"
  mv "${TMP_ENV}" .env
  chmod 600 .env

  echo ""
  echo "Created .env with secure random N8N_ENCRYPTION_KEY and POSTGRES_PASSWORD."
  echo "IMPORTANT: Save N8N_ENCRYPTION_KEY from .env in your password manager!"
  echo "Next: Set N8N_WEBHOOK_URL and CLOUDFLARE_TUNNEL_TOKEN in .env, then re-run this script."
  echo ""
else
  echo ".env already exists; keeping your existing keys."
fi

echo "Pulling latest Docker images..."
docker compose pull

echo "Starting PostgreSQL 16 + n8n..."
if grep -qE '^CLOUDFLARE_TUNNEL_TOKEN=[[:space:]]*[^[:space:]#]+' .env; then
  echo "Cloudflare Tunnel token detected — starting with --profile tunnel..."
  docker compose --profile tunnel up -d
else
  docker compose up -d
fi

echo "Waiting for health checks..."
sleep 5
docker compose ps
echo ""
echo "Server ready! Local n8n editor: http://localhost:5678"
