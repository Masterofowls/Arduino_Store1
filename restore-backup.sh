#!/bin/bash

# Restore backup script

BACKUP_DIR="/var/backups/arduino-store"
DB_NAME="arduino_store"
DB_USER="arduino_user"

if [ -z "$1" ]; then
    echo "Usage: ./restore-backup.sh <backup-file>"
    echo "Available backups:"
    ls -lh $BACKUP_DIR/
    exit 1
fi

BACKUP_FILE=$1

if [ ! -f "$BACKUP_FILE" ]; then
    echo "Backup file not found: $BACKUP_FILE"
    exit 1
fi

echo "Restoring from $BACKUP_FILE..."

# Stop application
sudo supervisorctl stop arduino-store

# Restore database
gunzip -c $BACKUP_FILE | psql -U $DB_USER -d $DB_NAME

# Start application
sudo supervisorctl start arduino-store

echo "✓ Restore complete"
