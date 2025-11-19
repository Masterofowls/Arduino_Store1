# Complete Google Cloud VPS Deployment Guide
## Django Arduino Store Application

This guide provides comprehensive step-by-step instructions for deploying your Django application to Google Cloud Platform (GCP) with Docker, Nginx, and Let's Encrypt SSL.

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Architecture Overview](#architecture-overview)
3. [Part 1: Google Cloud Setup](#part-1-google-cloud-setup)
4. [Part 2: Domain Configuration](#part-2-domain-configuration)
5. [Part 3: Application Deployment](#part-3-application-deployment)
6. [Part 4: SSL & Nginx Configuration](#part-4-ssl--nginx-configuration)
7. [Part 5: Monitoring & Maintenance](#part-5-monitoring--maintenance)
8. [Troubleshooting](#troubleshooting)
9. [Security Best Practices](#security-best-practices)

---

## Prerequisites

### Required Software (on your local machine)

1. **Google Cloud CLI** - https://cloud.google.com/sdk/docs/install
2. **Git** - https://git-scm.com/downloads
3. **Domain Name** - Purchase from any registrar (Namecheap, GoDaddy, etc.)
4. **Google Cloud Account** - https://cloud.google.com (free tier available)

### Knowledge Requirements

- Basic command-line experience
- Familiarity with Docker and Docker Compose
- Understanding of DNS and domain pointing
- Basic Linux/Unix commands

### Optional but Recommended

- SSH key setup for secure access
- Domain admin access to change DNS records

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                     Client Browser                          │
└────────────────────────────┬────────────────────────────────┘
                             │ HTTPS
                             ▼
┌─────────────────────────────────────────────────────────────┐
│                    Google Cloud VPS                         │
│  (Ubuntu 22.04 LTS, e2-medium machine type)                 │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌───────────────────────────────────────────────────────┐ │
│  │         Nginx (Reverse Proxy) - Port 443             │ │
│  │  Handles HTTPS, SSL/TLS, Static Files, Caching      │ │
│  └────────────────┬────────────────────────────────────┘ │
│                   │ HTTP (localhost:8000)                │
│  ┌────────────────▼────────────────────────────────────┐ │
│  │  Docker Container - Django Application             │ │
│  │  - Gunicorn (WSGI Server)                          │ │
│  │  - Port 8000                                        │ │
│  │  - Multiple workers                                │ │
│  └────────────────┬───────────┬────────────────────────┘ │
│                   │           │                          │
│  ┌────────────────▼──┐  ┌────▼──────────────────────┐   │
│  │  PostgreSQL DB    │  │  Redis Cache/Celery      │   │
│  │  Port 5432        │  │  Port 6379               │   │
│  │  (Docker)         │  │  (Docker)                │   │
│  └───────────────────┘  └──────────────────────────┘   │
│                                                         │
│  ┌────────────────────────────────────────────────────┐ │
│  │  Certbot - SSL Certificate Management             │ │
│  │  Auto-renewal: 30 days before expiry               │ │
│  └────────────────────────────────────────────────────┘ │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

---

## Part 1: Google Cloud Setup

### Step 1.1: Install Google Cloud CLI

**Windows (PowerShell)**

```powershell
# Download the installer
Invoke-WebRequest -Uri "https://dl.google.com/dl/cloudsdk/channels/rapid/GoogleCloudSDKInstaller.exe" -OutFile "$env:TEMP\GoogleCloudSDKInstaller.exe"

# Run the installer
& "$env:TEMP\GoogleCloudSDKInstaller.exe"

# Verify installation
gcloud --version
```

**macOS**

```bash
curl https://sdk.cloud.google.com | bash
exec -l $SHELL
gcloud --version
```

**Linux**

```bash
curl https://sdk.cloud.google.com | bash
exec -l $SHELL
gcloud --version
```

### Step 1.2: Initialize Google Cloud CLI

```bash
# Login to Google Cloud
gcloud auth login

# Follow the browser prompt to authenticate

# List available projects
gcloud projects list
```

### Step 1.3: Clone the Repository

```bash
# Clone from GitHub
git clone https://github.com/your-username/Arduino_Store.git
cd Arduino_Store

# Make scripts executable (Linux/macOS)
chmod +x gcp-setup.sh gcp-deploy.sh
```

### Step 1.4: Run Google Cloud Setup Script

The setup script automates GCP project and compute instance creation.

```bash
# Basic usage (uses default values)
bash gcp-setup.sh

# Or provide custom parameters
bash gcp-setup.sh arduino-store "Arduino Store" us-central1-a arduino-store e2-medium
```

**Parameters Explained:**

| Parameter | Default | Example |
|-----------|---------|---------|
| PROJECT_ID | arduino-store-[timestamp] | arduino-store-prod |
| PROJECT_NAME | Arduino Store | My Arduino Store |
| ZONE | us-central1-a | europe-west1-b |
| INSTANCE_NAME | arduino-store | arduino-store-prod |
| MACHINE_TYPE | e2-medium | e2-standard-2 |

**Script Output:**

The script will output important information:

```
Instance Information:
  External IP: 35.192.123.45
  Internal IP: 10.128.0.2
  Zone: us-central1-a
```

Save the **External IP address** - you'll need it for DNS configuration.

### Step 1.5: Verify Google Cloud Resources

```bash
# Set your project ID
gcloud config set project YOUR_PROJECT_ID

# List instances
gcloud compute instances list

# Describe your instance
gcloud compute instances describe arduino-store --zone=us-central1-a

# List firewall rules
gcloud compute firewall-rules list
```

---

## Part 2: Domain Configuration

### Step 2.1: Point Domain to Google Cloud

1. **Get External IP from Google Cloud**
   ```bash
   gcloud compute instances describe arduino-store --zone=us-central1-a \
     --format='value(networkInterfaces[0].accessConfigs[0].natIP)'
   ```

2. **Update Domain DNS Records**
   
   Log into your domain registrar's control panel:
   
   - **A Record for root domain:**
     ```
     Type: A
     Name: @ (or blank)
     Value: YOUR_EXTERNAL_IP
     TTL: 300
     ```
   
   - **A Record for www subdomain:**
     ```
     Type: A
     Name: www
     Value: YOUR_EXTERNAL_IP
     TTL: 300
     ```
   
   **Example (Namecheap):**
   - Go to Dashboard → Domain List → Manage
   - Click on DNS Records
   - Add/edit A records for @ and www
   - Set both to your external IP

### Step 2.2: Verify DNS Propagation

DNS changes can take 5-48 hours to propagate globally.

```bash
# Check DNS resolution (Windows PowerShell)
Resolve-DnsName -Name arduino-store.example.com -Type A

# Check DNS resolution (Linux/macOS)
dig arduino-store.example.com
nslookup arduino-store.example.com

# Ping your domain
ping arduino-store.example.com
```

You should see responses with your external IP address.

### Step 2.3: SSH into Your Instance

**Using gcloud CLI (recommended):**

```bash
gcloud compute ssh arduino-store --zone=us-central1-a
```

**Using SSH directly:**

```bash
# Get your external IP
EXTERNAL_IP=$(gcloud compute instances describe arduino-store \
  --zone=us-central1-a \
  --format='value(networkInterfaces[0].accessConfigs[0].natIP)')

# SSH into instance
ssh -i ~/.ssh/google_compute_engine ubuntu@$EXTERNAL_IP
```

Once connected, you should see:
```
Welcome to Ubuntu 22.04 LTS
```

---

## Part 3: Application Deployment

### Step 3.1: Prepare for Deployment (on your local machine)

Before running the deployment script, prepare your configuration:

**1. Copy environment template:**

```bash
cp .env.production .env
```

**2. Edit .env with production values:**

```bash
# Generate a secure SECRET_KEY
python -c "from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())"

# Update .env with the output
```

**Edit the .env file with your values:**

```env
DEBUG=False
SECRET_KEY=your-generated-secret-key
ALLOWED_HOSTS=arduino-store.example.com,www.arduino-store.example.com
DB_PASSWORD=your-secure-database-password
REDIS_PASSWORD=your-secure-redis-password
EMAIL_HOST_USER=your-email@gmail.com
EMAIL_HOST_PASSWORD=your-app-specific-password
CORS_ALLOWED_ORIGINS=https://arduino-store.example.com
```

**Important Environment Variables:**

| Variable | Purpose | Example |
|----------|---------|---------|
| DEBUG | Enable/disable debug mode | False (always False in production) |
| SECRET_KEY | Django security key | Generate with: `openssl rand -base64 50` |
| ALLOWED_HOSTS | Domains that can access app | arduino-store.example.com |
| DB_PASSWORD | Database password | Use strong password |
| REDIS_PASSWORD | Redis cache password | Use strong password |
| EMAIL_* | Email configuration | Gmail SMTP settings |

### Step 3.2: Transfer Files to Google Cloud

```bash
# Push your code to GitHub first
git add .
git commit -m "Production deployment configuration"
git push origin main

# The deployment script will clone from GitHub
# No need to manually transfer files
```

### Step 3.3: Run Deployment Script on Google Cloud

**Connect to your instance:**

```bash
gcloud compute ssh arduino-store --zone=us-central1-a
```

**On the instance, clone and deploy:**

```bash
# Clone your repository
git clone https://github.com/your-username/Arduino_Store.git
cd Arduino_Store

# Make deployment script executable
chmod +x gcp-deploy.sh

# Run deployment (requires sudo for some operations)
sudo ./gcp-deploy.sh

# When prompted, enter your domain
# Example: arduino-store.example.com
```

**Script Steps:**

The deployment script will:

1. ✓ Update system packages
2. ✓ Install dependencies (Docker, Docker Compose, Nginx, Certbot)
3. ✓ Create application user
4. ✓ Clone your Git repository
5. ✓ Set up Docker containers (Django, PostgreSQL, Redis, Celery)
6. ✓ Configure Nginx as reverse proxy
7. ✓ Generate SSL certificates with Let's Encrypt
8. ✓ Enable auto-renewal for SSL certificates
9. ✓ Configure logging and monitoring

**Typical deployment time: 10-15 minutes**

### Step 3.4: Monitor Deployment Progress

In another terminal, you can monitor the logs:

```bash
# SSH into the instance again
gcloud compute ssh arduino-store --zone=us-central1-a

# View Docker container logs
docker-compose logs -f

# View Nginx logs
tail -f /var/log/nginx/error.log

# Check if containers are running
docker ps
```

---

## Part 4: SSL & Nginx Configuration

### Step 4.1: Verify SSL Certificate

```bash
# SSH into your instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Check certificate details
sudo certbot certificates

# Expected output:
# Found the following certs:
#   Certificate Name: arduino-store.example.com
#   Domains: arduino-store.example.com, www.arduino-store.example.com
#   Expiry Date: 2024-12-15
#   Auto-renewal: enabled
```

### Step 4.2: Test Nginx Configuration

```bash
# SSH into your instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Test Nginx configuration
sudo nginx -t

# Expected output: successful

# Check Nginx status
sudo systemctl status nginx

# View Nginx logs
sudo tail -f /var/log/nginx/access.log
sudo tail -f /var/log/nginx/error.log
```

### Step 4.3: Verify Application Accessibility

```bash
# Test from your local machine
curl -I https://arduino-store.example.com

# Expected response:
# HTTP/2 200
# Server: nginx
# Content-Type: text/html

# Open in browser
# https://arduino-store.example.com
```

### Step 4.4: Nginx Configuration Details

The deployment script creates Nginx configuration at:
```
/etc/nginx/sites-available/arduino-store
```

**Key Features:**

✓ HTTP to HTTPS redirect (port 80 → 443)
✓ SSL/TLS with modern ciphers
✓ Security headers (HSTS, X-Content-Type-Options)
✓ Gzip compression
✓ Static file caching (30 days)
✓ Proxy to Django (Gunicorn on port 8000)
✓ Client max upload size (10MB)

**Example Nginx Configuration:**

```nginx
upstream arduino_store {
    server 127.0.0.1:8000;
}

server {
    listen 80;
    server_name arduino-store.example.com www.arduino-store.example.com;
    
    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }
    
    location / {
        return 301 https://$host$request_uri;
    }
}

server {
    listen 443 ssl http2;
    server_name arduino-store.example.com www.arduino-store.example.com;
    
    ssl_certificate /etc/letsencrypt/live/arduino-store.example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/arduino-store.example.com/privkey.pem;
    
    # SSL Configuration
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    
    # Security Headers
    add_header Strict-Transport-Security "max-age=31536000" always;
    add_header X-Content-Type-Options "nosniff" always;
    
    location / {
        proxy_pass http://arduino_store;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
    
    location /static/ {
        alias /opt/arduino-store/staticfiles/;
        expires 30d;
    }
    
    location /media/ {
        alias /opt/arduino-store/media/;
        expires 7d;
    }
}
```

---

## Part 5: Monitoring & Maintenance

### Step 5.1: Create Django Admin User

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Navigate to deployment directory
cd /opt/arduino-store

# Create admin user
sudo docker-compose exec web python manage.py createsuperuser

# Follow prompts:
# Username: admin
# Email: admin@arduino-store.example.com
# Password: (enter secure password)

# Access admin panel at:
# https://arduino-store.example.com/admin
```

### Step 5.2: Monitor Application Logs

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Docker logs
docker-compose -f /opt/arduino-store/docker-compose.prod.yml logs -f web

# Django logs
tail -f /opt/arduino-store/logs/django.log

# Nginx access logs
sudo tail -f /var/log/nginx/access.log

# Nginx error logs
sudo tail -f /var/log/nginx/error.log

# Check container health
docker ps

# View resource usage
docker stats
```

### Step 5.3: Backup Database

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Create backup directory
mkdir -p /opt/backups

# Backup PostgreSQL
sudo docker-compose -f /opt/arduino-store/docker-compose.prod.yml \
  exec -T db pg_dump -U ${DB_USER} ${DB_NAME} > \
  /opt/backups/arduino_store_$(date +%Y%m%d_%H%M%S).sql

# List backups
ls -lh /opt/backups/

# Download backup to local machine
gcloud compute scp arduino-store:/opt/backups/arduino_store_*.sql . \
  --zone=us-central1-a
```

### Step 5.4: SSL Certificate Renewal

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Check certificate expiry
sudo certbot certificates

# Manual renewal (usually not needed - auto-renewal is enabled)
sudo certbot renew --dry-run

# Check renewal timer
sudo systemctl status certbot.timer

# View renewal logs
sudo journalctl -u certbot.timer
```

### Step 5.5: Update Application

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Navigate to app directory
cd /opt/arduino-store

# Pull latest code
git pull origin main

# Rebuild Docker images
docker-compose build

# Restart containers
docker-compose restart web

# Run migrations if needed
docker-compose exec web python manage.py migrate

# Check logs
docker-compose logs -f web
```

### Step 5.6: Database Migrations

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

cd /opt/arduino-store

# Check pending migrations
docker-compose exec web python manage.py showmigrations

# Apply migrations
docker-compose exec web python manage.py migrate

# Create new migration (if you've modified models)
docker-compose exec web python manage.py makemigrations

# View migration history
docker-compose exec web python manage.py showmigrations store
```

### Step 5.7: Scaling Resources

When your application grows, you may need to scale:

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Check current resource usage
docker stats

# If you need more resources, upgrade your instance type:
# Stop the instance
gcloud compute instances stop arduino-store --zone=us-central1-a

# Change machine type to larger instance (e.g., e2-standard-2)
gcloud compute instances set-machine-type arduino-store \
  --machine-type e2-standard-2 --zone=us-central1-a

# Restart the instance
gcloud compute instances start arduino-store --zone=us-central1-a

# Verify new machine type
gcloud compute instances describe arduino-store --zone=us-central1-a \
  --format='value(machineType)'
```

---

## Troubleshooting

### Issue: Domain not resolving to IP

**Solution:**

```bash
# Clear DNS cache
ipconfig /flushdns (Windows)
sudo dscacheutil -flushcache (macOS)
sudo systemctl restart nscd (Linux)

# Wait 5-15 minutes for DNS propagation
# Check DNS with:
nslookup arduino-store.example.com

# If still not working, verify DNS records in your registrar's control panel
```

### Issue: SSL certificate not installing

**Solution:**

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Manually request certificate
sudo certbot certonly --standalone \
  -d arduino-store.example.com \
  -d www.arduino-store.example.com

# Or use Nginx webroot method
sudo certbot certonly --webroot \
  --webroot-path=/var/www/certbot \
  -d arduino-store.example.com \
  -d www.arduino-store.example.com

# Restart Nginx
sudo systemctl restart nginx
```

### Issue: Application won't start

**Solution:**

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

cd /opt/arduino-store

# Check container logs
docker-compose logs web

# Check if containers are running
docker ps

# Restart containers
docker-compose restart

# Check .env file
cat .env | head -20

# Rebuild images
docker-compose build --no-cache
```

### Issue: Static files not loading

**Solution:**

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

cd /opt/arduino-store

# Recollect static files
docker-compose exec web python manage.py collectstatic --noinput --clear

# Check permissions
ls -la staticfiles/

# Restart Nginx
sudo systemctl restart nginx
```

### Issue: Database connection errors

**Solution:**

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

cd /opt/arduino-store

# Check if database container is running
docker ps | grep postgres

# View database logs
docker-compose logs db

# Test database connection
docker-compose exec db psql -U arduino_user -d arduino_store -c "SELECT 1;"

# If database won't start, check disk space
df -h

# If full, clean Docker resources
docker system prune -a --volumes
```

### Issue: High memory/CPU usage

**Solution:**

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Check resource usage
docker stats

# Check which container is consuming resources
docker top container_name

# Reduce worker count (temporarily)
# Edit /opt/arduino-store/docker-compose.prod.yml
# Change workers from 4 to 2

docker-compose restart web

# Consider upgrading instance type:
# See "Scaling Resources" section above
```

### Issue: Certbot renewal fails

**Solution:**

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Check renewal hooks
cat /etc/letsencrypt/renewal-hooks/post/docker-reload.sh

# Manual renewal
sudo certbot renew --force-renewal

# Check timer
sudo systemctl status certbot.timer

# View timer logs
sudo journalctl -u certbot.timer -n 50

# Ensure webroot exists
ls -la /var/www/certbot/
```

---

## Security Best Practices

### 1. Keep System Updated

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Enable automatic updates
sudo apt-get install -y unattended-upgrades
sudo systemctl enable unattended-upgrades
sudo systemctl start unattended-upgrades
```

### 2. Configure Firewall Rules

```bash
# Allow only necessary ports
gcloud compute firewall-rules update allow-http \
  --source-ranges=0.0.0.0/0

gcloud compute firewall-rules update allow-https \
  --source-ranges=0.0.0.0/0

# Restrict SSH access (optional, more secure)
gcloud compute firewall-rules update allow-ssh \
  --source-ranges=YOUR_LOCAL_IP/32

# List current rules
gcloud compute firewall-rules list
```

### 3. Use Strong Passwords

```
✓ Minimum 16 characters
✓ Mix uppercase, lowercase, numbers, symbols
✓ Avoid dictionary words
✓ Use different passwords for each service
✓ Store securely (password manager)

Generate with: openssl rand -base64 50
```

### 4. Environment Variables Security

```bash
# Never commit .env to GitHub
# Add to .gitignore
echo ".env" >> .gitignore
echo ".env.local" >> .gitignore

# Use environment files only on server
chmod 600 /opt/arduino-store/.env

# For sensitive data, use Google Cloud Secret Manager
gcloud secrets create django-secret-key --data-file=-
```

### 5. Enable Logging and Monitoring

```bash
# Enable Google Cloud Monitoring
gcloud compute instances create-with-monitoring

# Monitor disk usage
gcloud compute ssh arduino-store --zone=us-central1-a
watch df -h

# Monitor logs
gcloud logging read "resource.type=gce_instance AND resource.labels.instance_id=INSTANCE_ID"
```

### 6. Regular Backups

```bash
# Automated backup script
# Create /opt/backup.sh

#!/bin/bash
BACKUP_DIR="/opt/backups"
RETENTION_DAYS=30

# Create backup
docker-compose exec -T db pg_dump -U ${DB_USER} ${DB_NAME} | \
  gzip > ${BACKUP_DIR}/backup_$(date +%Y%m%d_%H%M%S).sql.gz

# Delete old backups
find ${BACKUP_DIR} -mtime +${RETENTION_DAYS} -delete

# Schedule with cron
# 0 2 * * * /opt/backup.sh
```

### 7. HTTPS Only

```
✓ All traffic forced to HTTPS
✓ HSTS headers enabled (31536000 seconds = 1 year)
✓ SSL certificates auto-renewed
✓ Modern TLS versions only (1.2+)
```

### 8. Disable Debug Mode

```
✓ DEBUG=False in production
✓ ALLOWED_HOSTS configured correctly
✓ SECRET_KEY strong and secret
✓ Database password strong
```

### 9. Regular Updates

```bash
# Weekly: Check for security updates
gcloud compute ssh arduino-store --zone=us-central1-a
sudo apt update && apt list --upgradable

# Monthly: Review logs and backups
# Quarterly: Security audit of configuration
# Annually: Review SSL certificates and renewal process
```

### 10. Monitor for Suspicious Activity

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Check recent login attempts
sudo lastlog

# View failed login attempts
sudo grep "Failed password" /var/log/auth.log | tail -20

# Check open connections
sudo netstat -tuln

# List running processes
ps aux
```

---

## Post-Deployment Checklist

- [ ] Domain is pointing to correct IP
- [ ] Application accessible at https://your-domain.com
- [ ] Admin panel accessible at https://your-domain.com/admin
- [ ] SSL certificate installed and valid
- [ ] HTTP redirects to HTTPS
- [ ] Static files loading correctly
- [ ] Media files uploadable
- [ ] Database connected and working
- [ ] Logs are being generated
- [ ] Backup system configured
- [ ] Monitoring enabled
- [ ] Security settings applied
- [ ] Email notifications working

---

## Useful Commands Reference

### Google Cloud

```bash
# Project management
gcloud config list                    # Show current configuration
gcloud projects list                  # List all projects
gcloud config set project PROJECT_ID  # Set active project

# Instance management
gcloud compute instances list          # List all instances
gcloud compute instances describe NAME # Get instance details
gcloud compute instances start NAME    # Start instance
gcloud compute instances stop NAME     # Stop instance
gcloud compute instances delete NAME   # Delete instance

# SSH
gcloud compute ssh INSTANCE_NAME --zone=ZONE  # SSH into instance

# Firewalls
gcloud compute firewall-rules list    # List firewall rules
gcloud compute firewall-rules create  # Create rule
gcloud compute firewall-rules delete  # Delete rule
```

### Docker & Docker Compose

```bash
# Container commands
docker ps                             # List running containers
docker ps -a                          # List all containers
docker logs CONTAINER_ID              # View container logs
docker-compose up -d                  # Start services
docker-compose down                   # Stop services
docker-compose restart                # Restart services
docker-compose build                  # Build images
docker system prune -a                # Clean up unused resources

# Exec commands (inside container)
docker-compose exec web python manage.py shell
docker-compose exec db psql -U user
```

### Django

```bash
# Management commands
python manage.py migrate              # Run database migrations
python manage.py createsuperuser      # Create admin user
python manage.py collectstatic        # Collect static files
python manage.py check                # Check configuration
python manage.py shell                # Django shell

# Inside Docker
docker-compose exec web python manage.py [command]
```

### Nginx & SSL

```bash
# Nginx
sudo systemctl start nginx             # Start Nginx
sudo systemctl stop nginx              # Stop Nginx
sudo systemctl restart nginx           # Restart Nginx
sudo nginx -t                          # Test configuration
sudo tail -f /var/log/nginx/access.log  # View access logs
sudo tail -f /var/log/nginx/error.log   # View error logs

# Certbot SSL
sudo certbot certificates             # List certificates
sudo certbot renew --dry-run           # Test renewal
sudo certbot certificates --format=csv # Export cert info
```

---

## Support & Resources

- **Google Cloud Documentation:** https://cloud.google.com/docs
- **Docker Documentation:** https://docs.docker.com
- **Django Documentation:** https://docs.djangoproject.com
- **Nginx Documentation:** https://nginx.org/en/docs/
- **Let's Encrypt:** https://letsencrypt.org
- **Certbot Documentation:** https://certbot.eff.org

---

## Frequently Asked Questions

### Q: How much will this cost?

**A:** Google Cloud e2-medium instances cost approximately $20-30/month with sustained use discounts. Always monitor your billing dashboard.

### Q: Can I use a free tier instance?

**A:** Yes, Google Cloud offers free tier instances, but they have limitations. e2-micro instances are free, but not recommended for production.

### Q: How do I scale the application?

**A:** Upgrade instance type, increase worker count, add load balancing, or use Google Cloud Run for serverless deployment.

### Q: Is my data secure?

**A:** Yes, with proper configuration: strong passwords, SSL encryption, firewall rules, regular backups, and security updates.

### Q: How do I handle database backups?

**A:** Automate with cron jobs, use cloud storage buckets, or implement managed database services.

### Q: Can I use my existing domain?

**A:** Yes, any domain registered at any registrar works. Just update DNS records to point to your Google Cloud IP.

---

## Version History

- **v1.0** - Initial deployment guide
- **Updated:** November 2024

---

**Happy Deploying! 🚀**

For questions or issues, refer to the troubleshooting section or check official documentation links above.
