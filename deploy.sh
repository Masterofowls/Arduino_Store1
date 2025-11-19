#!/bin/bash

# Arduino Store Deployment Script
# Deploy to Google Cloud VPS with Nginx and Let's Encrypt

set -e

echo "🚀 Starting Arduino Store deployment..."

# Configuration
DOMAIN="arduino-store.example.com"
PROJECT_DIR="/var/www/arduino-store"
APP_PORT=8000
USER="arduinostore"
VENV_PATH="$PROJECT_DIR/.venv"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

print_info() {
    echo -e "${YELLOW}[i]${NC} $1"
}

# Step 1: Update system
print_info "Updating system packages..."
sudo apt-get update
sudo apt-get upgrade -y

# Step 2: Install dependencies
print_info "Installing system dependencies..."
sudo apt-get install -y \
    python3.11 \
    python3.11-venv \
    python3-pip \
    postgresql \
    postgresql-contrib \
    nginx \
    certbot \
    python3-certbot-nginx \
    git \
    curl \
    wget \
    redis-server \
    supervisor

print_status "System dependencies installed"

# Step 3: Create system user
if ! id "$USER" &>/dev/null; then
    print_info "Creating system user: $USER"
    sudo useradd -m -s /bin/bash $USER
    sudo usermod -aG www-data $USER
    print_status "User created"
else
    print_info "User $USER already exists"
fi

# Step 4: Clone or update project
print_info "Setting up project directory..."
if [ ! -d "$PROJECT_DIR" ]; then
    sudo mkdir -p $PROJECT_DIR
    sudo chown $USER:$USER $PROJECT_DIR
fi

# Step 5: Create virtual environment
print_info "Creating Python virtual environment..."
python3.11 -m venv $VENV_PATH
source $VENV_PATH/bin/activate

# Step 6: Install Python packages
print_info "Installing Python dependencies..."
cd $PROJECT_DIR
pip install --upgrade pip setuptools wheel
pip install -r requirements.txt gunicorn

print_status "Python dependencies installed"

# Step 7: Setup PostgreSQL
print_info "Setting up PostgreSQL database..."
sudo -u postgres psql <<EOF
CREATE DATABASE arduino_store;
CREATE USER arduino_user WITH PASSWORD 'change_this_password';
ALTER ROLE arduino_user SET client_encoding TO 'utf8';
ALTER ROLE arduino_user SET default_transaction_isolation TO 'read committed';
ALTER ROLE arduino_user SET default_transaction_deferrable TO on;
ALTER ROLE arduino_user SET default_transaction_deferrable TO on;
GRANT ALL PRIVILEGES ON DATABASE arduino_store TO arduino_user;
EOF

print_status "PostgreSQL setup complete"

# Step 8: Django migrations
print_info "Running Django migrations..."
python manage.py migrate
python manage.py collectstatic --noinput

print_status "Django setup complete"

# Step 9: Create superuser (if needed)
print_info "Creating Django superuser (optional)..."
# python manage.py createsuperuser

# Step 10: Setup Gunicorn with Supervisor
print_info "Setting up Gunicorn with Supervisor..."
sudo tee /etc/supervisor/conf.d/arduino-store.conf > /dev/null <<EOF
[program:arduino-store]
directory=$PROJECT_DIR
command=$VENV_PATH/bin/gunicorn \
    --workers 3 \
    --worker-class sync \
    --bind 127.0.0.1:$APP_PORT \
    --access-logfile $PROJECT_DIR/logs/access.log \
    --error-logfile $PROJECT_DIR/logs/error.log \
    --timeout 60 \
    arduino_store.wsgi:application
user=$USER
autostart=true
autorestart=true
redirect_stderr=true
stdout_logfile=$PROJECT_DIR/logs/gunicorn.log
EOF

sudo mkdir -p $PROJECT_DIR/logs
sudo chown $USER:$USER $PROJECT_DIR/logs

sudo supervisorctl reread
sudo supervisorctl update
sudo supervisorctl start arduino-store

print_status "Gunicorn configured"

# Step 11: Setup Nginx
print_info "Configuring Nginx reverse proxy..."
sudo tee /etc/nginx/sites-available/arduino-store > /dev/null <<EOF
upstream arduino_store {
    server 127.0.0.1:$APP_PORT;
}

# Redirect HTTP to HTTPS (after SSL is set up)
server {
    listen 80;
    listen [::]:80;
    server_name $DOMAIN www.$DOMAIN;
    return 301 https://\$server_name\$request_uri;
}

# HTTPS server block
server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name $DOMAIN www.$DOMAIN;
    client_max_body_size 20M;

    # SSL configuration (will be updated by Let's Encrypt)
    # ssl_certificate /etc/letsencrypt/live/$DOMAIN/fullchain.pem;
    # ssl_certificate_key /etc/letsencrypt/live/$DOMAIN/privkey.pem;
    # include /etc/letsencrypt/options-ssl-nginx.conf;
    # ssl_dhparam /etc/letsencrypt/ssl-dhparams.pem;

    # Security headers
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains; preload" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header Referrer-Policy "strict-origin-when-cross-origin" always;
    add_header Permissions-Policy "geolocation=(), microphone=(), camera=()" always;

    # Gzip compression
    gzip on;
    gzip_vary on;
    gzip_types text/plain text/css text/xml text/javascript application/x-javascript application/xml+rss;

    # Static files
    location /static/ {
        alias $PROJECT_DIR/staticfiles/;
        expires 30d;
        add_header Cache-Control "public, immutable";
    }

    # Media files
    location /media/ {
        alias $PROJECT_DIR/media/;
        expires 7d;
    }

    # Proxy to Django
    location / {
        proxy_pass http://arduino_store;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_redirect off;
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
    }

    # Health check endpoint
    location /health/ {
        access_log off;
        return 200 "healthy\n";
        add_header Content-Type text/plain;
    }
}
EOF

# Enable Nginx site
if [ -L /etc/nginx/sites-enabled/arduino-store ]; then
    sudo rm /etc/nginx/sites-enabled/arduino-store
fi
sudo ln -s /etc/nginx/sites-available/arduino-store /etc/nginx/sites-enabled/

# Remove default site if it exists
sudo rm -f /etc/nginx/sites-enabled/default

# Test Nginx configuration
sudo nginx -t

# Reload Nginx
sudo systemctl reload nginx

print_status "Nginx configured"

# Step 12: Setup Let's Encrypt SSL
print_info "Setting up Let's Encrypt SSL certificate..."
print_info "Make sure your domain DNS is pointing to this server's IP address"
print_info "Update DOMAIN variable and run the following commands manually:"
print_info "sudo certbot certonly --nginx -d $DOMAIN -d www.$DOMAIN"
print_info "sudo certbot renew --dry-run"

# Step 13: Setup automatic SSL renewal
print_info "Setting up automatic SSL renewal with cron..."
sudo tee /etc/cron.d/certbot-renewal > /dev/null <<EOF
0 3 * * * root /usr/bin/certbot renew --quiet --renew-hook "systemctl reload nginx"
EOF

print_status "SSL renewal cron job created"

# Step 14: Setup Redis (for caching)
print_info "Starting Redis server..."
sudo systemctl start redis-server
sudo systemctl enable redis-server

print_status "Redis started"

# Step 15: Firewall rules
print_info "Configuring firewall..."
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw --force enable

print_status "Firewall configured"

# Step 16: Verify deployment
print_info "Verifying deployment..."
curl -s http://localhost/health/ > /dev/null && print_status "Deployment successful!" || print_error "Deployment verification failed"

echo ""
print_status "Arduino Store deployment completed!"
echo ""
echo "Next steps:"
echo "1. Update .env file with production settings"
echo "2. Setup Let's Encrypt SSL: sudo certbot certonly --nginx -d $DOMAIN"
echo "3. Update Nginx SSL configuration in /etc/nginx/sites-available/arduino-store"
echo "4. Reload Nginx: sudo systemctl reload nginx"
echo "5. Visit https://$DOMAIN to verify the site"
echo ""
