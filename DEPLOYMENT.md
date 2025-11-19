# Deployment Guide - Arduino Store to Google Cloud

## Prerequisites

1. **Google Cloud Account** - Sign up at https://cloud.google.com
2. **gcloud CLI** - Install from https://cloud.google.com/sdk/docs/install
3. **Domain** - Point your domain to the server IP
4. **SSH Key** - For secure access

## Step 1: Create Google Cloud Project

```bash
# Set project name
export PROJECT_ID="arduino-store-prod"
export PROJECT_NAME="Arduino Store Production"

# Create project
gcloud projects create $PROJECT_ID --name="$PROJECT_NAME"

# Set as default
gcloud config set project $PROJECT_ID
```

## Step 2: Create Compute Engine Instance

```bash
# Set variables
export ZONE="us-central1-a"
export INSTANCE_NAME="arduino-store"
export MACHINE_TYPE="e2-medium"
export IMAGE_FAMILY="ubuntu-2204-lts"
export BOOT_DISK_SIZE="30GB"

# Create instance
gcloud compute instances create $INSTANCE_NAME \
  --zone=$ZONE \
  --machine-type=$MACHINE_TYPE \
  --boot-disk-size=$BOOT_DISK_SIZE \
  --image-family=$IMAGE_FAMILY \
  --image-project=ubuntu-os-cloud \
  --metadata-from-file startup-script=startup.sh \
  --tags=http-server,https-server \
  --enable-display-device=false \
  --no-user-output-enabled
```

## Step 3: Configure Firewall Rules

```bash
# Allow HTTP
gcloud compute firewall-rules create allow-http \
  --allow=tcp:80 \
  --source-ranges=0.0.0.0/0 \
  --target-tags=http-server

# Allow HTTPS
gcloud compute firewall-rules create allow-https \
  --allow=tcp:443 \
  --source-ranges=0.0.0.0/0 \
  --target-tags=https-server

# Allow SSH
gcloud compute firewall-rules create allow-ssh \
  --allow=tcp:22 \
  --source-ranges=0.0.0.0/0
```

## Step 4: Connect to Instance

```bash
# SSH into instance
gcloud compute ssh $INSTANCE_NAME --zone=$ZONE

# OR use Cloud Shell
# gcloud cloud-shell ssh
```

## Step 5: Deploy Application

Once connected to the instance:

```bash
# Clone repository
cd ~
git clone https://github.com/your-username/Arduino_Store.git
cd Arduino_Store

# Make deployment script executable
chmod +x deploy.sh
chmod +x backup.sh

# Run deployment
sudo ./deploy.sh
```

## Step 6: Configure SSL Certificate

```bash
# Setup Let's Encrypt (after DNS is configured)
sudo certbot certonly --nginx -d arduino-store.example.com -d www.arduino-store.example.com

# Uncomment SSL section in Nginx config
sudo nano /etc/nginx/sites-available/arduino-store

# Reload Nginx
sudo systemctl reload nginx

# Test renewal
sudo certbot renew --dry-run
```

## Step 7: Configure Domain DNS

Point your domain DNS records:

```
A Record: arduino-store.example.com  -> [YOUR_SERVER_IP]
A Record: www.arduino-store.example.com -> [YOUR_SERVER_IP]
```

Wait for DNS propagation (usually 5-30 minutes).

## Step 8: Final Setup

```bash
# SSH into server
gcloud compute ssh $INSTANCE_NAME --zone=$ZONE

# Create Django superuser
cd /var/www/arduino-store
source .venv/bin/activate
python manage.py createsuperuser

# Verify deployment
curl -s http://localhost/health/
```

## Step 9: Setup Monitoring

### Google Cloud Monitoring

```bash
# Enable Monitoring API
gcloud services enable monitoring.googleapis.com

# Create alert policy for high CPU
gcloud alpha monitoring policies create \
  --notification-channels=CHANNEL_ID \
  --display-name="Arduino Store - High CPU" \
  --condition-display-name="CPU > 80%"
```

### Application Logs

```bash
# View recent logs
tail -f /var/www/arduino-store/logs/django.log
tail -f /var/www/arduino-store/logs/gunicorn.log
tail -f /var/www/arduino-store/logs/nginx_error.log
```

## Step 10: Automated Backups

```bash
# Add backup cron job
sudo crontab -e

# Add this line:
0 2 * * * /var/www/arduino-store/backup.sh >> /var/log/arduino-store-backup.log 2>&1
```

## Maintenance Commands

### Restart Services

```bash
# Restart Gunicorn
sudo supervisorctl restart arduino-store

# Restart Nginx
sudo systemctl reload nginx

# Restart all Arduino services
sudo supervisorctl restart arduino-store:*
```

### Database Maintenance

```bash
# Run migrations
cd /var/www/arduino-store
source .venv/bin/activate
python manage.py migrate

# Collect static files
python manage.py collectstatic --noinput

# Clear cache
python manage.py shell
>>> from django.core.cache import cache
>>> cache.clear()
```

### Monitor System Resources

```bash
# Check disk usage
df -h

# Check memory usage
free -h

# Monitor processes
htop

# Check Nginx status
sudo systemctl status nginx
```

## Troubleshooting

### 502 Bad Gateway Error

1. Check Gunicorn status:
```bash
sudo supervisorctl status arduino-store
```

2. Restart if needed:
```bash
sudo supervisorctl restart arduino-store
```

3. Check logs:
```bash
tail -f /var/www/arduino-store/logs/gunicorn.log
```

### SSL Certificate Issues

```bash
# Check certificate expiry
sudo openssl x509 -in /etc/letsencrypt/live/arduino-store.example.com/cert.pem -noout -enddate

# Manual renewal
sudo certbot renew --force-renewal
```

### Database Connection Issues

```bash
# Test PostgreSQL
psql -U arduino_user -d arduino_store -c "SELECT 1;"

# Check PostgreSQL status
sudo systemctl status postgresql
```

### High Memory Usage

```bash
# Restart Gunicorn workers
sudo supervisorctl restart arduino-store

# Check for memory leaks
ps aux | grep gunicorn
```

## Performance Optimization

### Enable Caching

Update `.env`:
```
CACHE_BACKEND=django.core.cache.backends.redis.RedisCache
CACHE_TIMEOUT=3600
```

### Database Optimization

```bash
# Analyze tables
sudo -u postgres psql -d arduino_store -c "ANALYZE;"

# Vacuum tables
sudo -u postgres psql -d arduino_store -c "VACUUM ANALYZE;"
```

### Nginx Optimization

The deployment includes:
- Gzip compression
- Browser caching
- SSL optimization
- Rate limiting

## Scaling Considerations

### Horizontal Scaling (Multiple Instances)

1. Create Load Balancer
2. Create instance template
3. Create instance group
4. Attach to load balancer

### Database Scaling

1. Enable PostgreSQL replication
2. Setup read replicas
3. Use connection pooling (PgBouncer)

## Cost Management

### Reduce Costs

1. Use e2-small instance (for low traffic)
2. Enable auto-scaling
3. Use committed use discounts
4. Setup budget alerts

### Monitor Costs

```bash
# View billing dashboard
# https://console.cloud.google.com/billing

# Set budget alert
gcloud billing budgets create \
  --billing-account=BILLING_ACCOUNT_ID \
  --display-name="Arduino Store Budget" \
  --budget-amount=50
```

## Backup & Recovery

### Create Backup

```bash
./backup.sh
```

### Restore from Backup

```bash
./restore-backup.sh /var/backups/arduino-store/db-20240115-020000.sql.gz
```

## Security Hardening

### Firewall Rules

```bash
# Restrict to specific IPs
gcloud compute firewall-rules create restrict-admin \
  --allow=tcp:22,tcp:8000 \
  --source-ranges=YOUR_IP/32
```

### SSL/TLS

```bash
# Verify SSL
sudo openssl s_client -connect arduino-store.example.com:443
```

### Security Updates

```bash
# Enable auto-patching
sudo apt-get install unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades
```

## Next Steps

1. ✅ Configure analytics
2. ✅ Setup error monitoring (Sentry)
3. ✅ Configure CDN (Cloud CDN)
4. ✅ Setup load balancer
5. ✅ Implement auto-scaling
6. ✅ Setup database replication

---

For more help: https://cloud.google.com/compute/docs
