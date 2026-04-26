#!/bin/bash
set -e

# Restore script for Forgejo and PostgreSQL

if [ -z "$1" ]; then
    echo "Usage: $0 <backup_prefix>"
    echo "Example: $0 forgejo_backup_20240115_120000"
    echo
    echo "Available backups:"
    ls -1 backups/*.sql 2>/dev/null | sed 's/_db\.sql//' | sed 's/backups\///' || echo "No backups found"
    exit 1
fi

BACKUP_PREFIX="$1"
BACKUP_DIR="${BACKUP_DIR:-./backups}"

DB_BACKUP="${BACKUP_DIR}/${BACKUP_PREFIX}_db.sql"
DATA_BACKUP="${BACKUP_DIR}/${BACKUP_PREFIX}_data.tar.gz"

# Check backup files exist
if [ ! -f "$DB_BACKUP" ]; then
    echo "Error: Database backup not found: $DB_BACKUP"
    exit 1
fi

if [ ! -f "$DATA_BACKUP" ]; then
    echo "Error: Data backup not found: $DATA_BACKUP"
    exit 1
fi

# Load environment
if [ -f .env ]; then
    source .env
fi

FORGEJO_CONTAINER_ID=$(docker compose ps -q forgejo)
if [ -z "$FORGEJO_CONTAINER_ID" ]; then
    echo "Error: Forgejo container is not running. Start the stack once with: docker compose up -d"
    exit 1
fi

FORGEJO_DATA_VOLUME=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/data"}}{{.Name}}{{end}}{{end}}' "$FORGEJO_CONTAINER_ID")
if [ -z "$FORGEJO_DATA_VOLUME" ]; then
    echo "Error: Could not find the Docker volume mounted at /data in the Forgejo container."
    exit 1
fi

echo "WARNING: This will overwrite current data!"
read -p "Are you sure you want to restore from ${BACKUP_PREFIX}? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    echo "Aborted."
    exit 1
fi

# Stop Forgejo (keep database running)
echo "Stopping Forgejo..."
docker compose stop forgejo

# Restore PostgreSQL database
echo "Restoring PostgreSQL database..."
docker compose exec -T postgres psql -U "${POSTGRES_USER:-forgejo}" -d postgres -c "DROP DATABASE IF EXISTS ${POSTGRES_DB:-forgejo};"
docker compose exec -T postgres psql -U "${POSTGRES_USER:-forgejo}" -d postgres -c "CREATE DATABASE ${POSTGRES_DB:-forgejo};"
docker compose exec -T postgres psql -U "${POSTGRES_USER:-forgejo}" "${POSTGRES_DB:-forgejo}" < "$DB_BACKUP"

# Restore Forgejo data volume
echo "Restoring Forgejo data..."
docker run --rm \
    -v "${FORGEJO_DATA_VOLUME}":/data \
    -v "$(pwd)/${BACKUP_DIR}":/backup \
    alpine sh -c "rm -rf /data/* && tar xzf /backup/${BACKUP_PREFIX}_data.tar.gz -C /data"

# Start Forgejo
echo "Starting Forgejo..."
docker compose start forgejo

echo "Restore complete!"
