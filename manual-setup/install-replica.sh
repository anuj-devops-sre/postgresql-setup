#!/bin/bash
# Run this on the REPLICA EC2 instance
# Usage: ./install-replica.sh <primary_ip> <repl_user> <repl_password>
# Example: ./install-replica.sh 10.0.1.10 repl_user ReplPass123!

PRIMARY_IP=$1
REPL_USER=$2
REPL_PASSWORD=$3
PG_VERSION="16"

if [ -z "$PRIMARY_IP" ] || [ -z "$REPL_USER" ] || [ -z "$REPL_PASSWORD" ]; then
  echo "ERROR: Missing arguments."
  echo "Usage: ./install-replica.sh <primary_ip> <repl_user> <repl_password>"
  exit 1
fi

echo "=== Installing PostgreSQL ${PG_VERSION} ==="
sudo apt-get update
sudo apt-get install -y curl ca-certificates gnupg
sudo install -d /usr/share/postgresql-common/pgdg
curl -fsSL https://www.postgresql.org/media/keys/ACCC4CF8.asc | sudo gpg --dearmor -o /usr/share/postgresql-common/pgdg/apt.postgresql.org.gpg
echo "deb [signed-by=/usr/share/postgresql-common/pgdg/apt.postgresql.org.gpg] https://apt.postgresql.org/pub/repos/apt $(. /etc/os-release && echo $VERSION_CODENAME)-pgdg main" | sudo tee /etc/apt/sources.list.d/pgdg.list

sudo apt-get update
sudo apt-get install -y postgresql-${PG_VERSION}

echo "=== Stopping PostgreSQL to wipe and re-clone data directory ==="
sudo systemctl stop postgresql

DATA_DIR="/var/lib/postgresql/${PG_VERSION}/main"
sudo rm -rf "${DATA_DIR}"
sudo mkdir -p "${DATA_DIR}"
sudo chown postgres:postgres "${DATA_DIR}"
sudo chmod 700 "${DATA_DIR}"

echo "=== Running pg_basebackup from Primary (${PRIMARY_IP}) ==="
export PGPASSWORD="${REPL_PASSWORD}"

sudo -u postgres PGPASSWORD="${REPL_PASSWORD}" pg_basebackup \
  -h "${PRIMARY_IP}" \
  -D "${DATA_DIR}" \
  -U "${REPL_USER}" \
  -P -v \
  -X stream \
  -R \
  -S replica_slot_1

if [ $? -ne 0 ]; then
  echo "ERROR: pg_basebackup failed!"
  exit 1
fi

echo "=== Starting PostgreSQL as Standby ==="
sudo systemctl start postgresql

echo ""
echo "=== Verifying Standby Status ==="
sleep 5
sudo -u postgres psql -c "SELECT pg_is_in_recovery();"
sudo -u postgres psql -c "SELECT status, sent_lsn, write_lsn, replay_lsn FROM pg_stat_wal_receiver;" 2>/dev/null

echo ""
echo "Done! pg_is_in_recovery should return 't' (true) - confirms this is a streaming replica."
echo "Run this on the PRIMARY to check connected replicas:"
echo "  sudo -u postgres psql -c \"SELECT client_addr, state, sync_state FROM pg_stat_replication;\""
