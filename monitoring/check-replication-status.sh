#!/bin/bash
# Run on PRIMARY to check connected replicas and replay lag

echo "=== Connected Replicas (run on PRIMARY) ==="
sudo -u postgres psql -c "SELECT client_addr, state, sync_state, sent_lsn, replay_lsn FROM pg_stat_replication;"

echo ""
echo "=== Replication Slots ==="
sudo -u postgres psql -c "SELECT slot_name, active, restart_lsn FROM pg_replication_slots;"

echo ""
echo "=== Replication Lag in Seconds (run on REPLICA instead) ==="
echo "sudo -u postgres psql -c \"SELECT now() - pg_last_xact_replay_timestamp() AS replication_lag;\""
