#!/bin/bash
# Full PostgreSQL backup using pg_dumpall - run on the primary
# Usage: ./backup.sh

BACKUP_DIR="/opt/postgres-backups"
DATE=$(date +%Y-%m-%d_%H-%M-%S)
RETENTION_DAYS=7

sudo mkdir -p $BACKUP_DIR

echo "=== Starting PostgreSQL Backup: $DATE ==="

sudo -u postgres pg_dumpall | gzip > "${BACKUP_DIR}/full_backup_${DATE}.sql.gz"

if [ $? -eq 0 ]; then
  sudo chmod 600 "${BACKUP_DIR}/full_backup_${DATE}.sql.gz"
  echo "Backup successful: ${BACKUP_DIR}/full_backup_${DATE}.sql.gz"
else
  echo "ERROR: Backup failed!"
  exit 1
fi

echo "=== Cleaning up backups older than ${RETENTION_DAYS} days ==="
find $BACKUP_DIR -name "full_backup_*.sql.gz" -mtime +${RETENTION_DAYS} -delete

echo "=== Current Backups ==="
ls -lh $BACKUP_DIR

echo "Done!"
