#!/bin/bash
# Run this on the PRIMARY EC2 instance
# Usage: ./install-primary.sh <repl_user> <repl_password> <allowed_cidr>
# Example: ./install-primary.sh repl_user ReplPass123! 10.0.0.0/16

REPL_USER=${1:-repl_user}
REPL_PASSWORD=${2:-ReplPass123!}
ALLOWED_CIDR=${3:-0.0.0.0/0}
PG_VERSION="16"

echo "=== Installing PostgreSQL ${PG_VERSION} ==="
sudo apt-get update
sudo apt-get install -y curl ca-certificates gnupg
sudo install -d /usr/share/postgresql-common/pgdg
curl -fsSL https://www.postgresql.org/media/keys/ACCC4CF8.asc | sudo gpg --dearmor -o /usr/share/postgresql-common/pgdg/apt.postgresql.org.gpg
echo "deb [signed-by=/usr/share/postgresql-common/pgdg/apt.postgresql.org.gpg] https://apt.postgresql.org/pub/repos/apt $(. /etc/os-release && echo $VERSION_CODENAME)-pgdg main" | sudo tee /etc/apt/sources.list.d/pgdg.list

sudo apt-get update
sudo apt-get install -y postgresql-${PG_VERSION}

PG_CONF="/etc/postgresql/${PG_VERSION}/main/postgresql.conf"
PG_HBA="/etc/postgresql/${PG_VERSION}/main/pg_hba.conf"

echo "=== Configuring postgresql.conf for replication ==="
sudo tee -a "${PG_CONF}" > /dev/null << PGCONF

# --- Replication settings (added by install-primary.sh) ---
listen_addresses = '*'
wal_level = replica
max_wal_senders = 10
max_replication_slots = 10
hot_standby = on
PGCONF

echo "=== Configuring pg_hba.conf to allow replication connections ==="
sudo tee -a "${PG_HBA}" > /dev/null << PGHBA

# --- Replication access (added by install-primary.sh) ---
host    replication     ${REPL_USER}        ${ALLOWED_CIDR}         md5
host    all             all                 ${ALLOWED_CIDR}         md5
PGHBA

sudo systemctl restart postgresql

echo "=== Creating Replication User ==="
sudo -u postgres psql -c "CREATE ROLE ${REPL_USER} WITH REPLICATION LOGIN PASSWORD '${REPL_PASSWORD}';"

echo "=== Creating Replication Slot (optional, prevents WAL loss if replica disconnects) ==="
sudo -u postgres psql -c "SELECT pg_create_physical_replication_slot('replica_slot_1');"

echo ""
echo "=== Verifying ==="
sudo systemctl status postgresql --no-pager
sudo -u postgres psql -c "SELECT * FROM pg_replication_slots;"

echo ""
echo "Done! PostgreSQL primary ready on port 5432."
echo "Replication user: ${REPL_USER}"
echo "Use this server's private IP + replica_slot_1 in install-replica.sh"
