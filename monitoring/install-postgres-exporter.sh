#!/bin/bash
# Run this on BOTH primary and replica nodes
# Usage: ./install-postgres-exporter.sh <monitor_user> <monitor_password>

MONITOR_USER=${1:-pg_monitor_user}
MONITOR_PASSWORD=${2:-MonitorPass123!}
EXPORTER_VERSION="0.15.0"

echo "=== Creating Monitoring Role (with pg_monitor privileges) ==="
sudo -u postgres psql -c "CREATE ROLE ${MONITOR_USER} WITH LOGIN PASSWORD '${MONITOR_PASSWORD}';"
sudo -u postgres psql -c "GRANT pg_monitor TO ${MONITOR_USER};"

echo "=== Downloading postgres_exporter ==="
cd /tmp
wget -q "https://github.com/prometheus-community/postgres_exporter/releases/download/v${EXPORTER_VERSION}/postgres_exporter-${EXPORTER_VERSION}.linux-amd64.tar.gz"
tar -xzf "postgres_exporter-${EXPORTER_VERSION}.linux-amd64.tar.gz"
sudo mv "postgres_exporter-${EXPORTER_VERSION}.linux-amd64/postgres_exporter" /usr/local/bin/

echo "=== Creating systemd service ==="
sudo tee /etc/systemd/system/postgres_exporter.service > /dev/null << EXPSVC
[Unit]
Description=PostgreSQL Exporter
After=network.target postgresql.service

[Service]
Type=simple
Environment="DATA_SOURCE_NAME=postgresql://${MONITOR_USER}:${MONITOR_PASSWORD}@localhost:5432/postgres?sslmode=disable"
ExecStart=/usr/local/bin/postgres_exporter
Restart=always

[Install]
WantedBy=multi-user.target
EXPSVC

echo "=== Starting Exporter ==="
sudo systemctl daemon-reload
sudo systemctl enable postgres_exporter
sudo systemctl start postgres_exporter

echo ""
echo "=== Verifying ==="
sudo systemctl status postgres_exporter --no-pager
sleep 3
curl -s localhost:9187/metrics | head -20

echo ""
echo "Done! Metrics available at http://<node_ip>:9187/metrics"
