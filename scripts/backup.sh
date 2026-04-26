#!/bin/bash
set -e

# Backup script for Forgejo and PostgreSQL

BACKUP_DIR="${BACKUP_DIR:-./backups}"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="forgejo_backup_${DATE}"

echo "Creating backup: ${BACKUP_NAME}"

# Create backup directory
mkdir -p "${BACKUP_DIR}"

# Load environment
if [ -f .env ]; then
    source .env
fi

FORGEJO_CONTAINER_ID=$(docker compose ps -q forgejo)
if [ -z "$FORGEJO_CONTAINER_ID" ]; then
    echo "Error: Forgejo container is not running. Start it with: docker compose up -d forgejo"
    exit 1
fi

FORGEJO_DATA_VOLUME=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/data"}}{{.Name}}{{end}}{{end}}' "$FORGEJO_CONTAINER_ID")
if [ -z "$FORGEJO_DATA_VOLUME" ]; then
    echo "Error: Could not find the Docker volume mounted at /data in the Forgejo container."
    exit 1
fi

# Backup PostgreSQL database
echo "Backing up PostgreSQL database..."
docker compose exec -T postgres pg_dump -U "${POSTGRES_USER:-forgejo}" "${POSTGRES_DB:-forgejo}" > "${BACKUP_DIR}/${BACKUP_NAME}_db.sql"

# Backup Forgejo data volume
echo "Backing up Forgejo data..."
docker run --rm \
    -v "${FORGEJO_DATA_VOLUME}":/data:ro \
    -v "$(pwd)/${BACKUP_DIR}":/backup \
    alpine tar czf "/backup/${BACKUP_NAME}_data.tar.gz" -C /data .

echo "Backup complete!"
echo "Files:"
echo "  - ${BACKUP_DIR}/${BACKUP_NAME}_db.sql"
echo "  - ${BACKUP_DIR}/${BACKUP_NAME}_data.tar.gz"
echo
echo "To restore, see scripts/restore.sh"
