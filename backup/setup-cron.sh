#!/bin/bash
# Sets up a daily backup cron job at 4 AM
# Usage: ./setup-cron.sh

SCRIPT_PATH="/opt/postgresql-setup/backup/backup.sh"
CRON_JOB="0 4 * * * $SCRIPT_PATH >> /var/log/postgres-backup.log 2>&1"

( crontab -l 2>/dev/null | grep -v "$SCRIPT_PATH" ; echo "$CRON_JOB" ) | crontab -

echo "Cron job added:"
crontab -l | grep "$SCRIPT_PATH"
