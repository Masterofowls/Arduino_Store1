#!/bin/bash

# Google Cloud VPS Deployment Script
# Deploys Django app with Docker, Nginx, and Let's Encrypt SSL

set -e

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[i]${NC} $1"; }
print_success() { echo -e "${GREEN}[✓]${NC} $1"; }
print_error() { echo -e "${RED}[✗]${NC} $1"; }
print_warn() { echo -e "${YELLOW}[!]${NC} $1"; }

# Configuration - UPDATE THESE VALUES
DOMAIN="${DOMAIN:-arduino-store.example.com}"
APP_NAME="arduino-store"
DEPLOY_DIR="/opt/arduino-store"
REPO_URL="${REPO_URL:-https://github.com/your-username/Arduino_Store.git}"
REPO_BRANCH="${REPO_BRANCH:-main}"
APP_USER="app"
APP_GROUP="app"

print_info "======================================="
print_info "Arduino Store - Google Cloud Deployment"
print_info "======================================="
echo ""
echo "Configuration:"
echo "  Domain: $DOMAIN"
echo "  App Name: $APP_NAME"
echo "  Deploy Dir: $DEPLOY_DIR"
echo "  Repository: $REPO_URL"
echo "  Branch: $REPO_BRANCH"
echo ""

# Request domain if not set
if [ "$DOMAIN" = "arduino-store.example.com" ]; then
    read -p "Enter your domain (e.g., arduino-store.com): " DOMAIN
    if [ -z "$DOMAIN" ]; then
        print_error "Domain is required"
        exit 1
    fi
fi

# Check if running as root (required for some commands)
if [ "$EUID" -ne 0 ]; then
   print_error "This script must be run as root"
   exit 1
fi

# Step 1: Update system
print_info "Updating system packages..."
apt-get update
apt-get upgrade -y
print_success "System updated"

# Step 2: Install dependencies
print_info "Installing dependencies..."
apt-get install -y \
    curl \
    wget \
    git \
    build-essential \
    python3-dev \
    software-properties-common \
    apt-transport-https \
    ca-certificates \
    gnupg \
    lsb-release \
    nginx \
    certbot \
    python3-certbot-nginx

print_success "Dependencies installed"

# Step 3: Install Docker and Docker Compose
print_info "Installing Docker..."
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
rm get-docker.sh

print_info "Installing Docker Compose..."
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
docker-compose --version

print_success "Docker installed"

# Step 4: Create app user and directories
print_info "Setting up application user and directories..."
if ! id "$APP_USER" &>/dev/null; then
    useradd -m -s /bin/bash -G docker $APP_USER
    print_success "User $APP_USER created"
else
    usermod -aG docker $APP_USER
    print_warn "User $APP_USER already exists"
fi

mkdir -p $DEPLOY_DIR
chown -R $APP_USER:$APP_GROUP $DEPLOY_DIR
print_success "Directories created"

# Step 5: Clone or update repository
print_info "Setting up repository..."
if [ -d "$DEPLOY_DIR/.git" ]; then
    print_info "Repository already exists, pulling latest changes..."
    cd $DEPLOY_DIR
    sudo -u $APP_USER git fetch origin
    sudo -u $APP_USER git checkout $REPO_BRANCH
    sudo -u $APP_USER git pull origin $REPO_BRANCH
else
    print_info "Cloning repository..."
    sudo -u $APP_USER git clone --branch $REPO_BRANCH $REPO_URL $DEPLOY_DIR
fi
print_success "Repository ready"

# Step 6: Copy environment file
print_info "Setting up environment..."
if [ ! -f "$DEPLOY_DIR/.env" ]; then
    if [ -f "$DEPLOY_DIR/.env.example" ]; then
        cp $DEPLOY_DIR/.env.example $DEPLOY_DIR/.env
        print_warn "Created .env file from template - PLEASE EDIT WITH PRODUCTION VALUES:"
        print_warn "  Location: $DEPLOY_DIR/.env"
        echo ""
        print_warn "Critical values to update:"
        echo "  - SECRET_KEY (generate: openssl rand -base64 50)"
        echo "  - DEBUG=False"
        echo "  - ALLOWED_HOSTS=your-domain.com,www.your-domain.com"
        echo "  - DB_ENGINE=django.db.backends.postgresql"
        echo "  - Database credentials"
        echo ""
        read -p "Press Enter after updating .env file..."
    else
        print_error ".env.example not found"
        exit 1
    fi
fi

# Step 7: Build Docker images
print_info "Building Docker images..."
cd $DEPLOY_DIR
docker-compose build --no-cache
print_success "Docker images built"

# Step 8: Start services
print_info "Starting Docker containers..."
docker-compose up -d
print_success "Containers started"

# Step 9: Run migrations
print_info "Running database migrations..."
docker-compose exec -T web python manage.py migrate
print_success "Migrations completed"

# Step 10: Collect static files
print_info "Collecting static files..."
docker-compose exec -T web python manage.py collectstatic --noinput
print_success "Static files collected"

# Step 11: Configure Nginx
print_info "Configuring Nginx..."
cat > /etc/nginx/sites-available/arduino-store << EOF
# Arduino Store - Nginx Configuration

upstream arduino_store {
    server 127.0.0.1:8000;
}

# HTTP to HTTPS redirect
server {
    listen 80;
    listen [::]:80;
    server_name $DOMAIN www.$DOMAIN;
    
    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }
    
    location / {
        return 301 https://\$host\$request_uri;
    }
}

# HTTPS Server
server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name $DOMAIN www.$DOMAIN;

    # SSL placeholders - will be updated by certbot
    ssl_certificate /etc/letsencrypt/live/$DOMAIN/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/$DOMAIN/privkey.pem;

    # SSL Configuration
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;
    ssl_stapling on;
    ssl_stapling_verify on;

    # Security Headers
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains; preload" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header Referrer-Policy "no-referrer-when-downgrade" always;

    client_max_body_size 10M;

    location / {
        proxy_pass http://arduino_store;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_redirect off;
        proxy_buffering off;
    }

    location /static/ {
        alias $DEPLOY_DIR/staticfiles/;
        expires 30d;
        add_header Cache-Control "public, immutable";
    }

    location /media/ {
        alias $DEPLOY_DIR/media/;
        expires 7d;
    }
}
EOF

# Enable the site
if [ -L /etc/nginx/sites-enabled/arduino-store ]; then
    rm /etc/nginx/sites-enabled/arduino-store
fi
ln -s /etc/nginx/sites-available/arduino-store /etc/nginx/sites-enabled/

# Remove default site
rm -f /etc/nginx/sites-enabled/default

# Test nginx configuration
if nginx -t; then
    print_success "Nginx configured"
else
    print_error "Nginx configuration test failed"
    exit 1
fi

# Step 12: Set up SSL with Let's Encrypt
print_info "Setting up SSL Certificate with Let's Encrypt..."
mkdir -p /var/www/certbot

# Reload Nginx for certbot challenge
systemctl start nginx
systemctl reload nginx

# Request certificate
if [ ! -d "/etc/letsencrypt/live/$DOMAIN" ]; then
    print_info "Requesting SSL certificate for $DOMAIN..."
    certbot certonly --webroot \
        --webroot-path=/var/www/certbot \
        --non-interactive \
        --agree-tos \
        --no-eff-email \
        --email admin@$DOMAIN \
        -d $DOMAIN \
        -d www.$DOMAIN || {
        print_warn "Certbot setup failed - you may need to configure DNS first"
        print_warn "Retrying with standalone mode..."
        
        # Temporarily stop nginx for standalone verification
        systemctl stop nginx
        
        certbot certonly --standalone \
            --non-interactive \
            --agree-tos \
            --no-eff-email \
            --email admin@$DOMAIN \
            -d $DOMAIN \
            -d www.$DOMAIN
        
        systemctl start nginx
    }
    print_success "SSL certificate obtained"
else
    print_warn "SSL certificate already exists"
fi

# Step 13: Configure SSL auto-renewal
print_info "Setting up SSL auto-renewal..."
systemctl start certbot.timer
systemctl enable certbot.timer

# Add renewal hook to reload Docker
cat > /etc/letsencrypt/renewal-hooks/post/docker-reload.sh << 'EOF'
#!/bin/bash
systemctl reload nginx
EOF
chmod +x /etc/letsencrypt/renewal-hooks/post/docker-reload.sh

print_success "SSL auto-renewal configured"

# Step 14: Reload Nginx with SSL
print_info "Reloading Nginx with SSL configuration..."
systemctl reload nginx
print_success "Nginx reloaded"

# Step 15: Enable services
print_info "Enabling services..."
systemctl enable nginx
systemctl enable docker
print_success "Services enabled"

# Step 16: Setup log rotation
print_info "Setting up log rotation..."
cat > /etc/logrotate.d/arduino-store << EOF
$DEPLOY_DIR/logs/*.log {
    daily
    rotate 14
    compress
    delaycompress
    notifempty
    create 0640 $APP_USER $APP_GROUP
    postrotate
        docker-compose -f $DEPLOY_DIR/docker-compose.yml exec -T web kill -USR1 1 > /dev/null 2>&1 || true
    endscript
}
EOF
print_success "Log rotation configured"

# Summary
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deployment Completed Successfully!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Application Information:"
echo "  URL: https://$DOMAIN"
echo "  WWW: https://www.$DOMAIN"
echo "  Deploy Directory: $DEPLOY_DIR"
echo ""
echo "Useful Commands:"
echo "  View logs: docker-compose -f $DEPLOY_DIR/docker-compose.yml logs -f"
echo "  Django shell: docker-compose -f $DEPLOY_DIR/docker-compose.yml exec web python manage.py shell"
echo "  Create admin: docker-compose -f $DEPLOY_DIR/docker-compose.yml exec web python manage.py createsuperuser"
echo "  Restart app: docker-compose -f $DEPLOY_DIR/docker-compose.yml restart web"
echo "  Update app: cd $DEPLOY_DIR && git pull && docker-compose up -d"
echo ""
echo "SSL Certificate:"
echo "  Expires: $(certbot certificates 2>/dev/null | grep 'Expiry Date' | head -1)"
echo "  Auto-renewal: Enabled"
echo ""
echo "Next Steps:"
echo "1. Visit https://$DOMAIN to verify deployment"
echo "2. Create Django admin user"
echo "3. Monitor logs for any issues"
echo "4. Test admin panel at https://$DOMAIN/admin"
echo ""
