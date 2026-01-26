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

# Backup PostgreSQL database
echo "Backing up PostgreSQL database..."
docker compose exec -T postgres pg_dump -U "${POSTGRES_USER:-forgejo}" "${POSTGRES_DB:-forgejo}" > "${BACKUP_DIR}/${BACKUP_NAME}_db.sql"

# Backup Forgejo data volume
echo "Backing up Forgejo data..."
docker run --rm \
    -v self-hosted-git_forgejo_data:/data:ro \
    -v "$(pwd)/${BACKUP_DIR}":/backup \
    alpine tar czf "/backup/${BACKUP_NAME}_data.tar.gz" -C /data .

echo "Backup complete!"
echo "Files:"
echo "  - ${BACKUP_DIR}/${BACKUP_NAME}_db.sql"
echo "  - ${BACKUP_DIR}/${BACKUP_NAME}_data.tar.gz"
echo
echo "To restore, see scripts/restore.sh"
