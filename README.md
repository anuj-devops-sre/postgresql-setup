# PostgreSQL Production Setup - Primary-Replica Streaming Replication

Production-grade PostgreSQL setup on AWS EC2 with Primary-Replica streaming replication, using both Terraform (Infrastructure as Code) and manual shell scripts, plus Prometheus monitoring and backup/restore automation.

---

## Architecture

    [ PostgreSQL Primary ]  --(WAL streaming via replication slot)-->  [ PostgreSQL Replica ]
              |                                                                  |
        Writes go here                                                  Read-only standby
              |                                                                  |
        postgres_exporter (9187)                                     postgres_exporter (9187)
              |                                                                  |
              +----------------------- scraped by Prometheus -------------------+

    Daily backup via cron (pg_dumpall) on the primary

---

## Project Structure

    postgresql-setup/
    |-- terraform/
    |   |-- main.tf                      # Primary + Replica EC2, Security Group
    |   |-- variables.tf
    |   |-- outputs.tf
    |   |-- terraform.tfvars             # Fill before apply (gitignored)
    |-- manual-setup/
    |   |-- install-primary.sh           # PostgreSQL install + WAL config + repl user + slot
    |   |-- install-replica.sh           # pg_basebackup streaming replication setup
    |-- monitoring/
    |   |-- install-postgres-exporter.sh # Prometheus exporter (both nodes)
    |   |-- prometheus-postgres-scrape.yml
    |   |-- check-replication-status.sh  # Replica lag and connection check
    |-- backup/
    |   |-- backup.sh                    # pg_dumpall backup with retention
    |   |-- restore.sh                   # Restore from a backup file
    |   |-- setup-cron.sh                # Schedules daily backup at 4 AM
    |-- README.md

---

## Pre-requisites

- AWS CLI installed and configured (aws configure)
- Terraform installed (>= 1.0)
- AWS account with VPC ID, Subnet ID, EC2 Key Pair
- SSH client

---

## Method 1 - Terraform (Provision EC2 Instances)

### Step 1 - Fill terraform.tfvars

    vpc_id        = "vpc-xxxxxxxxx"
    subnet_id     = "subnet-xxxxxxxxx"
    ami_id        = "ami-0f58b397bc5c1f2e8"
    key_name      = "your-key-pair-name"
    replica_count = 1

### Step 2 - Apply

    cd terraform
    terraform init
    terraform plan
    terraform apply

Note primary_public_ip, primary_private_ip, and replica_public_ips from output.

---

## Method 2 - Manual Setup (Install + Configure Streaming Replication)

### Step 1 - Install on Primary

    scp -i your-key.pem manual-setup/install-primary.sh ubuntu@<primary_ip>:~
    ssh -i your-key.pem ubuntu@<primary_ip>
    chmod +x install-primary.sh
    ./install-primary.sh repl_user ReplPass123! 10.0.0.0/16

This creates a replication user, a physical replication slot (replica_slot_1), and opens pg_hba.conf to the given CIDR.

### Step 2 - Install on Replica

    scp -i your-key.pem manual-setup/install-replica.sh ubuntu@<replica_ip>:~
    ssh -i your-key.pem ubuntu@<replica_ip>
    chmod +x install-replica.sh
    ./install-replica.sh <primary_private_ip> repl_user ReplPass123!

This runs pg_basebackup to clone the primary's data directory and auto-configures standby mode (-R flag creates standby.signal and primary_conninfo).

### Step 3 - Verify Replication

On the replica:

    sudo -u postgres psql -c "SELECT pg_is_in_recovery();"

Should return t (true).

On the primary:

    sudo -u postgres psql -c "SELECT client_addr, state, sync_state FROM pg_stat_replication;"

Should show the replica's IP with state = streaming.

---

## Monitoring Setup

### Step 1 - Install Exporter on Both Nodes

    scp -i your-key.pem monitoring/install-postgres-exporter.sh ubuntu@<node_ip>:~
    chmod +x install-postgres-exporter.sh
    ./install-postgres-exporter.sh pg_monitor_user MonitorPass123!

### Step 2 - Add Scrape Config to Prometheus

Merge monitoring/prometheus-postgres-scrape.yml into your prometheus.yml, replacing placeholder IPs.

    curl -X POST http://localhost:9090/-/reload

### Step 3 - Check Replication Status Manually

    ./monitoring/check-replication-status.sh

Shows connected replicas, sync state, replication slots, and lag.

---

## Backup and Restore

### Manual Backup

    chmod +x backup/backup.sh
    sudo ./backup/backup.sh

Creates a gzip-compressed pg_dumpall backup (all databases and roles) in /opt/postgres-backups, 7-day retention.

### Schedule Daily Backup

    chmod +x backup/setup-cron.sh
    sudo ./backup/setup-cron.sh

Runs daily at 4 AM, logs to /var/log/postgres-backup.log.

### Restore from Backup

    chmod +x backup/restore.sh
    sudo ./backup/restore.sh /opt/postgres-backups/full_backup_2026-06-17_04-00-00.sql.gz

---

## Key Production Concepts Covered

- WAL-based streaming replication (Primary-Replica)
- Physical replication slots to prevent WAL loss on replica disconnect
- pg_basebackup for initial standby cloning
- Dedicated replication role with REPLICATION privilege only
- pg_monitor role for least-privilege Prometheus monitoring access
- pg_dumpall based logical backups with automated retention
- Replication lag monitoring via pg_stat_replication and pg_last_xact_replay_timestamp

---

## Cleanup

    cd terraform
    terraform destroy

---

## Author

Anuj - DevOps and SRE Engineer
Working with AWS, Kubernetes, Terraform, and Observability stacks in production.

GitHub: https://github.com/anuj-devops-sre
