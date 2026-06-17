#!/bin/bash
# Restore PostgreSQL from a pg_dumpall backup file
# Usage: ./restore.sh <backup_file.sql.gz>

BACKUP_FILE=$1

if [ -z "$BACKUP_FILE" ]; then
  echo "ERROR: Backup file required."
  echo "Usage: ./restore.sh <backup_file.sql.gz>"
  exit 1
fi

if [ ! -f "$BACKUP_FILE" ]; then
  echo "ERROR: File not found: $BACKUP_FILE"
  exit 1
fi

echo "=== WARNING: This will overwrite existing roles and databases ==="
read -p "Type 'yes' to continue: " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
  echo "Aborted."
  exit 1
fi

echo "=== Restoring from $BACKUP_FILE ==="
gunzip < "$BACKUP_FILE" | sudo -u postgres psql

if [ $? -eq 0 ]; then
  echo "Restore completed successfully."
else
  echo "ERROR: Restore failed!"
  exit 1
fi
