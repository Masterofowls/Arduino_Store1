#!/bin/bash

# Health Check and Monitoring Script for Arduino Store on Google Cloud
# Run periodically to monitor application health

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() { echo -e "${BLUE}=== $1 ===${NC}"; }
print_ok() { echo -e "${GREEN}✓${NC} $1"; }
print_warn() { echo -e "${YELLOW}⚠${NC} $1"; }
print_error() { echo -e "${RED}✗${NC} $1"; }

DEPLOY_DIR="/opt/arduino-store"
LOG_FILE="/var/log/arduino-store-health.log"

# Redirect output to log file and console
exec > >(tee -a "$LOG_FILE")
exec 2>&1

echo ""
print_header "Arduino Store Health Check"
echo "Timestamp: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

# Check 1: Docker Containers
print_header "Docker Containers Status"
cd $DEPLOY_DIR

RUNNING_CONTAINERS=$(docker ps -q | wc -l)
TOTAL_CONTAINERS=$(docker ps -a -q | wc -l)

if [ "$RUNNING_CONTAINERS" -eq 0 ]; then
    print_error "No running containers! Starting services..."
    docker-compose up -d
else
    print_ok "Running containers: $RUNNING_CONTAINERS / $TOTAL_CONTAINERS"
fi

# Check 2: Container Health
print_header "Container Health Details"
docker ps --format "table {{.Names}}\t{{.Status}}" 2>/dev/null | while read line; do
    if [[ ! -z "$line" && "$line" != "NAMES"* ]]; then
        echo "  $line"
    fi
done

# Check 3: Application Response
print_header "Application Accessibility"
HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:8000/ 2>/dev/null || echo "000")

if [ "$HTTP_STATUS" -eq 200 ] || [ "$HTTP_STATUS" -eq 301 ]; then
    print_ok "Application responding (HTTP $HTTP_STATUS)"
else
    print_error "Application not responding properly (HTTP $HTTP_STATUS)"
fi

# Check 4: Disk Space
print_header "Disk Space"
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')

if [ "$DISK_USAGE" -lt 80 ]; then
    print_ok "Disk usage: ${DISK_USAGE}%"
else
    print_warn "Disk usage high: ${DISK_USAGE}%"
fi

# Check 5: Memory Usage
print_header "Memory Usage"
MEM_TOTAL=$(free -m | awk 'NR==2 {print $2}')
MEM_USED=$(free -m | awk 'NR==2 {print $3}')
MEM_PERCENT=$((MEM_USED * 100 / MEM_TOTAL))

if [ "$MEM_PERCENT" -lt 80 ]; then
    print_ok "Memory usage: ${MEM_PERCENT}% (${MEM_USED}MB / ${MEM_TOTAL}MB)"
else
    print_warn "Memory usage high: ${MEM_PERCENT}% (${MEM_USED}MB / ${MEM_TOTAL}MB)"
fi

# Check 6: CPU Load
print_header "CPU Load"
LOAD=$(uptime | awk -F'load average:' '{print $2}')
print_ok "Current load:$LOAD"

# Check 7: Database Status
print_header "Database Status"
DB_STATUS=$(docker-compose exec -T db pg_isready -U arduino_user 2>/dev/null | grep "accepting" || echo "failed")

if [[ "$DB_STATUS" == *"accepting"* ]]; then
    print_ok "Database: Connected"
else
    print_error "Database: Not responding"
fi

# Check 8: Redis Status
print_header "Redis Status"
REDIS_STATUS=$(docker-compose exec -T redis redis-cli ping 2>/dev/null || echo "FAILED")

if [ "$REDIS_STATUS" = "PONG" ]; then
    print_ok "Redis: Connected (PONG)"
else
    print_warn "Redis: Not responding"
fi

# Check 9: Nginx Status
print_header "Nginx Status"
NGINX_STATUS=$(sudo systemctl is-active nginx)

if [ "$NGINX_STATUS" = "active" ]; then
    print_ok "Nginx: Running"
else
    print_error "Nginx: Not running (Status: $NGINX_STATUS)"
    print_warn "Attempting to restart Nginx..."
    sudo systemctl restart nginx
fi

# Check 10: SSL Certificate
print_header "SSL Certificate Status"
CERT_DOMAIN=$(sudo certbot certificates 2>/dev/null | grep "Certificate Name:" | head -1 | awk '{print $NF}' || echo "none")

if [ "$CERT_DOMAIN" != "none" ]; then
    CERT_EXPIRY=$(sudo certbot certificates 2>/dev/null | grep "Expiry Date:" | head -1 | awk '{print $NF}')
    DAYS_LEFT=$(( ($(date -d "$CERT_EXPIRY" +%s) - $(date +%s) ) / 86400 ))
    
    if [ "$DAYS_LEFT" -gt 30 ]; then
        print_ok "SSL Certificate: Valid ($DAYS_LEFT days remaining)"
    elif [ "$DAYS_LEFT" -gt 0 ]; then
        print_warn "SSL Certificate: Expiring soon ($DAYS_LEFT days remaining)"
    else
        print_error "SSL Certificate: Expired!"
    fi
else
    print_warn "SSL Certificate: Not found"
fi

# Check 11: Recent Errors
print_header "Recent Errors (last 10 lines from Nginx error log)"
RECENT_ERRORS=$(sudo tail -10 /var/log/nginx/error.log 2>/dev/null || echo "No errors found")

if [[ "$RECENT_ERRORS" == *"error"* ]] || [[ "$RECENT_ERRORS" == *"failed"* ]]; then
    print_warn "Recent errors detected:"
    echo "$RECENT_ERRORS" | head -5
else
    print_ok "No recent errors"
fi

# Check 12: Django Migrations
print_header "Database Migrations Status"
MIGRATION_STATUS=$(docker-compose exec -T web python manage.py showmigrations --plan 2>/dev/null | grep "\[ \]" | wc -l || echo "unknown")

if [ "$MIGRATION_STATUS" -eq 0 ]; then
    print_ok "All migrations applied"
else
    print_warn "Pending migrations: $MIGRATION_STATUS"
fi

# Check 13: Static Files
print_header "Static Files"
if [ -d "$DEPLOY_DIR/staticfiles" ] && [ "$(ls -A $DEPLOY_DIR/staticfiles)" ]; then
    FILE_COUNT=$(find $DEPLOY_DIR/staticfiles -type f | wc -l)
    print_ok "Static files collected: $FILE_COUNT files"
else
    print_warn "Static files directory empty or not found"
fi

# Check 14: Backup Status
print_header "Backup Status"
BACKUP_DIR="/opt/backups"

if [ -d "$BACKUP_DIR" ]; then
    LATEST_BACKUP=$(ls -t $BACKUP_DIR/*.sql.gz 2>/dev/null | head -1 || echo "none")
    
    if [ "$LATEST_BACKUP" != "none" ]; then
        BACKUP_AGE=$(( ($(date +%s) - $(stat -c %Y "$LATEST_BACKUP")) / 3600 ))
        print_ok "Latest backup: $BACKUP_AGE hours ago"
        
        if [ "$BACKUP_AGE" -gt 48 ]; then
            print_warn "Backup is older than 48 hours - consider running manual backup"
        fi
    else
        print_warn "No backups found"
    fi
else
    print_warn "Backup directory not found"
fi

# Summary
print_header "Health Check Summary"
echo ""
echo "For detailed logs, see: $LOG_FILE"
echo ""
echo "Useful commands:"
echo "  View full logs: tail -f $LOG_FILE"
echo "  Docker stats: docker stats"
echo "  Check application: curl http://127.0.0.1:8000/health/"
echo "  View Nginx errors: sudo tail -f /var/log/nginx/error.log"
echo ""

# Send alert if critical issues found
CRITICAL_ISSUES=0

if [ "$RUNNING_CONTAINERS" -eq 0 ]; then CRITICAL_ISSUES=$((CRITICAL_ISSUES + 1)); fi
if [ "$HTTP_STATUS" -ne 200 ] && [ "$HTTP_STATUS" -ne 301 ]; then CRITICAL_ISSUES=$((CRITICAL_ISSUES + 1)); fi
if [ "$NGINX_STATUS" != "active" ]; then CRITICAL_ISSUES=$((CRITICAL_ISSUES + 1)); fi

if [ "$CRITICAL_ISSUES" -gt 0 ]; then
    echo -e "${RED}ALERT: $CRITICAL_ISSUES critical issue(s) detected!${NC}"
    
    # Optional: Send email alert (configure your email settings)
    # echo "Critical issues detected in Arduino Store health check" | \
    #   mail -s "Arduino Store Alert" admin@example.com
else
    echo -e "${GREEN}All checks passed! Application is healthy.${NC}"
fi

echo ""
