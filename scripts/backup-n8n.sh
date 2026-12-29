#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  echo "ERROR: .env not found. Run ./scripts/setup-server.sh first."
  exit 1
fi

if ! docker inspect -f '{{.State.Running}}' n8n-postgres 2>/dev/null | grep -q true; then
  echo "ERROR: Container 'n8n-postgres' is not running. Start the stack first."
  exit 1
fi

if ! docker inspect -f '{{.State.Running}}' n8n-server 2>/dev/null | grep -q true; then
  echo "ERROR: Container 'n8n-server' is not running. Start the stack first."
  exit 1
fi

set -a
# shellcheck disable=SC1091
source .env
set +a

BACKUP_DIR="./backups"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
PG_FILE="${BACKUP_DIR}/n8n_pg_${TIMESTAMP}.sql.gz"
DATA_FILE="${BACKUP_DIR}/n8n_data_${TIMESTAMP}.tar.gz"
mkdir -p "${BACKUP_DIR}"

cleanup_on_error() {
  echo "ERROR: Backup failed — removing any incomplete snapshot files."
  rm -f "${PG_FILE}" "${DATA_FILE}"
}
trap cleanup_on_error ERR

echo "[1/2] Dumping PostgreSQL 16 database..."
docker exec n8n-postgres pg_dump -U "${POSTGRES_USER:-n8n}" "${POSTGRES_DB:-n8n}" \
  | gzip > "${PG_FILE}"

echo "[2/2] Archiving n8n_data volume..."
N8N_VOL=$(docker inspect -f '{{ range .Mounts }}{{ if eq .Destination "/home/node/.n8n" }}{{ .Name }}{{ end }}{{ end }}' n8n-server)
if [ -z "${N8N_VOL}" ]; then
  echo "ERROR: Could not locate Docker volume mounted at /home/node/.n8n."
  exit 1
fi
docker run --rm \
  -v "${N8N_VOL}:/data:ro" \
  -v "$PWD/${BACKUP_DIR}:/backup" \
  alpine tar czf "/backup/n8n_data_${TIMESTAMP}.tar.gz" -C /data .

trap - ERR

# Prune older snapshots, retaining the latest 14 backups
ls -1t "${BACKUP_DIR}"/n8n_pg_*.sql.gz 2>/dev/null | tail -n +15 | while IFS= read -r f; do rm -f "$f"; done
ls -1t "${BACKUP_DIR}"/n8n_data_*.tar.gz 2>/dev/null | tail -n +15 | while IFS= read -r f; do rm -f "$f"; done

echo "Backup complete in ${BACKUP_DIR}/"
echo "Reminder: Keep N8N_ENCRYPTION_KEY backed up separately in your password manager."
