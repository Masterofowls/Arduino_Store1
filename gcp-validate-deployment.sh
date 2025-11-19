#!/bin/bash

# Post-Deployment Validation Script
# Comprehensive checks to ensure deployment was successful

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_section() { echo ""; echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"; echo -e "${BLUE}$1${NC}"; echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"; }
print_ok() { echo -e "${GREEN}✓${NC} $1"; }
print_fail() { echo -e "${RED}✗${NC} $1"; }
print_warn() { echo -e "${YELLOW}⚠${NC} $1"; }
print_info() { echo -e "${BLUE}ℹ${NC} $1"; }

DEPLOY_DIR="/opt/arduino-store"
ERRORS=0
WARNINGS=0

print_section "Arduino Store - Post-Deployment Validation"

# Test 1: Directory Structure
print_section "1. Directory Structure Verification"

if [ -d "$DEPLOY_DIR" ]; then
    print_ok "Deployment directory exists: $DEPLOY_DIR"
else
    print_fail "Deployment directory NOT found: $DEPLOY_DIR"
    ERRORS=$((ERRORS + 1))
    exit 1
fi

if [ -f "$DEPLOY_DIR/docker-compose.prod.yml" ]; then
    print_ok "Docker Compose file found"
else
    print_fail "Docker Compose file NOT found"
    ERRORS=$((ERRORS + 1))
fi

if [ -f "$DEPLOY_DIR/.env" ]; then
    print_ok "Environment file found"
else
    print_fail "Environment file NOT found"
    ERRORS=$((ERRORS + 1))
fi

# Test 2: Docker Installation
print_section "2. Docker Installation"

if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version)
    print_ok "Docker installed: $DOCKER_VERSION"
else
    print_fail "Docker NOT installed"
    ERRORS=$((ERRORS + 1))
fi

if command -v docker-compose &> /dev/null; then
    DC_VERSION=$(docker-compose --version)
    print_ok "Docker Compose installed: $DC_VERSION"
else
    print_fail "Docker Compose NOT installed"
    ERRORS=$((ERRORS + 1))
fi

# Test 3: Container Status
print_section "3. Docker Container Status"

cd $DEPLOY_DIR

RUNNING=$(docker ps -q | wc -l)
TOTAL=$(docker ps -a -q | wc -l)

print_info "Running containers: $RUNNING / $TOTAL"

if [ $RUNNING -eq 0 ]; then
    print_fail "No containers are running!"
    print_warn "Starting containers..."
    docker-compose up -d
    sleep 5
    RUNNING=$(docker ps -q | wc -l)
fi

# Show container status
echo ""
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | tail -n +2 | while read line; do
    CONTAINER=$(echo "$line" | awk '{print $1}')
    STATUS=$(echo "$line" | awk '{print $2, $3, $4, $5, $6, $7}')
    
    if [[ "$STATUS" == *"Up"* ]]; then
        print_ok "$CONTAINER: $STATUS"
    else
        print_fail "$CONTAINER: $STATUS"
        ERRORS=$((ERRORS + 1))
    fi
done

# Test 4: Application Response
print_section "4. Application Response Test"

echo "Waiting for application to be ready..."
for i in {1..30}; do
    if curl -s http://127.0.0.1:8000/ > /dev/null 2>&1; then
        print_ok "Application responding on port 8000"
        break
    fi
    if [ $i -eq 30 ]; then
        print_fail "Application not responding after 30 seconds"
        ERRORS=$((ERRORS + 1))
    fi
    echo -n "."
    sleep 1
done
echo ""

# Test 5: HTTP Status Codes
print_section "5. HTTP Status Codes"

HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:8000/)
if [ "$HTTP_STATUS" -eq 200 ] || [ "$HTTP_STATUS" -eq 301 ]; then
    print_ok "Application returning HTTP $HTTP_STATUS"
else
    print_fail "Application returning HTTP $HTTP_STATUS (expected 200 or 301)"
    ERRORS=$((ERRORS + 1))
fi

# Test 6: Nginx Status
print_section "6. Nginx Configuration"

if sudo systemctl is-active --quiet nginx; then
    print_ok "Nginx is running"
else
    print_fail "Nginx is NOT running"
    print_warn "Starting Nginx..."
    sudo systemctl start nginx
    ERRORS=$((ERRORS + 1))
fi

if sudo nginx -t 2>&1 | grep -q "successful"; then
    print_ok "Nginx configuration is valid"
else
    print_fail "Nginx configuration has errors"
    sudo nginx -t
    ERRORS=$((ERRORS + 1))
fi

# Test 7: SSL Certificate
print_section "7. SSL Certificate"

DOMAIN=$(sudo certbot certificates 2>/dev/null | grep "Certificate Name:" | head -1 | awk '{print $NF}' || echo "")

if [ -z "$DOMAIN" ]; then
    print_warn "No SSL certificate found - may need to wait for Let's Encrypt setup"
    WARNINGS=$((WARNINGS + 1))
else
    print_ok "SSL certificate found for: $DOMAIN"
    
    EXPIRY=$(sudo certbot certificates 2>/dev/null | grep "Expiry Date:" | head -1 | awk '{print $NF}')
    DAYS_LEFT=$(( ($(date -d "$EXPIRY" +%s) - $(date +%s) ) / 86400 ))
    
    if [ $DAYS_LEFT -gt 30 ]; then
        print_ok "Certificate valid: $DAYS_LEFT days remaining"
    elif [ $DAYS_LEFT -gt 0 ]; then
        print_warn "Certificate expiring soon: $DAYS_LEFT days remaining"
        WARNINGS=$((WARNINGS + 1))
    else
        print_fail "Certificate EXPIRED!"
        ERRORS=$((ERRORS + 1))
    fi
fi

# Test 8: Database Connectivity
print_section "8. Database Connectivity"

if docker-compose exec -T db pg_isready -U arduino_user 2>/dev/null | grep -q "accepting"; then
    print_ok "Database is accepting connections"
else
    print_fail "Database is NOT accepting connections"
    ERRORS=$((ERRORS + 1))
fi

# Test 9: Database Migrations
print_section "9. Database Migrations"

PENDING=$(docker-compose exec -T web python manage.py showmigrations --plan 2>/dev/null | grep "\[ \]" | wc -l || echo "unknown")

if [ "$PENDING" = "unknown" ]; then
    print_warn "Could not determine migration status"
    WARNINGS=$((WARNINGS + 1))
elif [ "$PENDING" -eq 0 ]; then
    print_ok "All migrations applied"
else
    print_fail "Pending migrations: $PENDING"
    print_warn "Run: docker-compose exec web python manage.py migrate"
    ERRORS=$((ERRORS + 1))
fi

# Test 10: Static Files
print_section "10. Static Files"

if [ -d "$DEPLOY_DIR/staticfiles" ] && [ "$(ls -A $DEPLOY_DIR/staticfiles)" ]; then
    FILE_COUNT=$(find $DEPLOY_DIR/staticfiles -type f | wc -l)
    print_ok "Static files collected: $FILE_COUNT files"
else
    print_fail "Static files not collected"
    print_info "Run: docker-compose exec web python manage.py collectstatic --noinput"
    ERRORS=$((ERRORS + 1))
fi

# Test 11: Redis Connectivity
print_section "11. Redis Cache"

REDIS_STATUS=$(docker-compose exec -T redis redis-cli ping 2>/dev/null || echo "FAILED")

if [ "$REDIS_STATUS" = "PONG" ]; then
    print_ok "Redis is connected"
else
    print_warn "Redis status: $REDIS_STATUS"
    WARNINGS=$((WARNINGS + 1))
fi

# Test 12: Environment Variables
print_section "12. Environment Variables"

required_vars=("DEBUG" "SECRET_KEY" "ALLOWED_HOSTS" "DB_PASSWORD" "REDIS_PASSWORD")

for var in "${required_vars[@]}"; do
    if grep -q "^${var}=" "$DEPLOY_DIR/.env"; then
        VALUE=$(grep "^${var}=" "$DEPLOY_DIR/.env" | cut -d '=' -f2)
        if [ ${#VALUE} -gt 0 ]; then
            if [[ "$var" == *"PASSWORD"* ]] || [[ "$var" == *"KEY"* ]]; then
                print_ok "$var: [hidden]"
            else
                print_ok "$var: $VALUE"
            fi
        else
            print_fail "$var: NOT SET"
            ERRORS=$((ERRORS + 1))
        fi
    else
        print_fail "$var: NOT FOUND"
        ERRORS=$((ERRORS + 1))
    fi
done

# Test 13: System Resources
print_section "13. System Resources"

DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')
MEM_USAGE=$(free -m | awk 'NR==2 {print int($3*100/$2)}')
LOAD=$(uptime | awk -F'load average:' '{print $2}')

if [ $DISK_USAGE -lt 80 ]; then
    print_ok "Disk usage: $DISK_USAGE%"
else
    print_warn "Disk usage high: $DISK_USAGE%"
    WARNINGS=$((WARNINGS + 1))
fi

if [ $MEM_USAGE -lt 80 ]; then
    print_ok "Memory usage: $MEM_USAGE%"
else
    print_warn "Memory usage high: $MEM_USAGE%"
    WARNINGS=$((WARNINGS + 1))
fi

print_info "System load:$LOAD"

# Test 14: Backup Directory
print_section "14. Backup Configuration"

if [ -d "/opt/backups" ]; then
    print_ok "Backup directory exists"
    
    BACKUPS=$(ls -1 /opt/backups/*.sql.gz 2>/dev/null | wc -l || echo "0")
    if [ $BACKUPS -gt 0 ]; then
        LATEST=$(ls -t /opt/backups/*.sql.gz 2>/dev/null | head -1)
        AGE=$(stat -c %Y "$LATEST" 2>/dev/null | xargs -I {} sh -c 'echo $((($(date +%s) - {})/3600))')
        print_ok "Backups found: $BACKUPS (latest: ${AGE}h ago)"
    else
        print_warn "No backups found yet"
        WARNINGS=$((WARNINGS + 1))
    fi
else
    print_warn "Backup directory does not exist"
    WARNINGS=$((WARNINGS + 1))
fi

# Test 15: Logs
print_section "15. Application Logs"

if [ -f "$DEPLOY_DIR/logs/django.log" ]; then
    ERROR_COUNT=$(grep -i "error" "$DEPLOY_DIR/logs/django.log" | wc -l)
    print_ok "Django logs: $ERROR_COUNT errors found"
    
    if [ $ERROR_COUNT -gt 0 ]; then
        print_warn "Recent errors:"
        grep -i "error" "$DEPLOY_DIR/logs/django.log" | tail -3 | sed 's/^/  /'
    fi
else
    print_warn "Django log file not found"
    WARNINGS=$((WARNINGS + 1))
fi

# Summary
print_section "Validation Summary"

echo ""
if [ $ERRORS -eq 0 ]; then
    echo -e "${GREEN}✓ All validation tests passed!${NC}"
else
    echo -e "${RED}✗ Found $ERRORS critical error(s)${NC}"
fi

if [ $WARNINGS -gt 0 ]; then
    echo -e "${YELLOW}⚠ Found $WARNINGS warning(s)${NC}"
fi

echo ""
echo "Next Steps:"
echo "  1. Visit your application: https://your-domain.com"
echo "  2. Check admin panel: https://your-domain.com/admin"
echo "  3. Create admin user: docker-compose exec web python manage.py createsuperuser"
echo "  4. Monitor logs: tail -f $DEPLOY_DIR/logs/django.log"
echo "  5. Run health check: bash gcp-health-check.sh"
echo ""

if [ $ERRORS -gt 0 ]; then
    echo -e "${RED}Please fix the errors above before proceeding.${NC}"
    exit 1
else
    echo -e "${GREEN}Deployment validation complete!${NC}"
    exit 0
fi
