#!/bin/bash

# Backup script for Arduino Store
# Run this regularly with cron: 0 2 * * * /path/to/backup.sh

BACKUP_DIR="/var/backups/arduino-store"
DB_NAME="arduino_store"
DB_USER="arduino_user"
RETENTION_DAYS=30
PROJECT_DIR="/var/www/arduino-store"

# Create backup directory
mkdir -p $BACKUP_DIR

# Database backup
echo "Backing up database..."
pg_dump -U $DB_USER $DB_NAME | gzip > $BACKUP_DIR/db-$(date +%Y%m%d-%H%M%S).sql.gz

# Media files backup
echo "Backing up media files..."
tar -czf $BACKUP_DIR/media-$(date +%Y%m%d-%H%M%S).tar.gz $PROJECT_DIR/media/

# Clean old backups
echo "Cleaning old backups..."
find $BACKUP_DIR -type f -mtime +$RETENTION_DAYS -delete

echo "✓ Backup complete"
