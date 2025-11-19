# Google Cloud VPS - Quick Start Reference Guide

## 🚀 Quick Start (5 minutes)

### Prerequisites
- [ ] Google Cloud account (https://cloud.google.com)
- [ ] gcloud CLI installed
- [ ] Domain name with DNS access
- [ ] Repository pushed to GitHub

### Step 1: Setup Google Cloud (5 min)

```bash
# 1. Install gcloud CLI
# Windows: https://dl.google.com/dl/cloudsdk/channels/rapid/GoogleCloudSDKInstaller.exe
# macOS: curl https://sdk.cloud.google.com | bash
# Linux: curl https://sdk.cloud.google.com | bash

# 2. Authenticate
gcloud auth login

# 3. Clone repository
git clone https://github.com/your-username/Arduino_Store.git
cd Arduino_Store

# 4. Make scripts executable
chmod +x gcp-setup.sh gcp-deploy.sh

# 5. Run setup script
bash gcp-setup.sh
```

After completion, you'll see:
```
External IP: 35.192.123.45  ← SAVE THIS
```

### Step 2: Configure Domain (5 min)

1. Log into domain registrar (Namecheap, GoDaddy, etc.)
2. Find DNS Management section
3. Add two A records:

| Name | Type | Value | TTL |
|------|------|-------|-----|
| @ | A | 35.192.123.45 | 300 |
| www | A | 35.192.123.45 | 300 |

4. Wait 5-15 minutes for propagation

### Step 3: Deploy Application (10 min)

```bash
# 1. SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# 2. Clone and deploy
git clone https://github.com/your-username/Arduino_Store.git
cd Arduino_Store

# 3. Configure environment
cp .env.production .env
nano .env  # Edit with your production values

# 4. Deploy
sudo bash gcp-deploy.sh

# When prompted, enter your domain: arduino-store.example.com
```

### Step 4: Verify Deployment

```bash
# Wait 2-3 minutes for containers to start

# Open in browser:
# https://your-domain.com

# Access admin:
# https://your-domain.com/admin

# Create admin user:
gcloud compute ssh arduino-store --zone=us-central1-a
docker-compose exec web python manage.py createsuperuser
```

---

## 📋 Configuration Checklist

### Pre-Deployment

- [ ] GitHub account with repository
- [ ] Google Cloud account with billing enabled
- [ ] Domain name
- [ ] Email for Let's Encrypt
- [ ] Generated SECRET_KEY
- [ ] Database password
- [ ] Redis password
- [ ] Email SMTP credentials

### Post-Deployment

- [ ] Domain resolves to application
- [ ] HTTPS working
- [ ] Admin panel accessible
- [ ] Static files loading
- [ ] Media upload working
- [ ] Email notifications working

---

## 🛠️ Common Commands

### SSH into instance
```bash
gcloud compute ssh arduino-store --zone=us-central1-a
```

### View application logs
```bash
docker-compose -f /opt/arduino-store/docker-compose.prod.yml logs -f web
```

### Create admin user
```bash
docker-compose -f /opt/arduino-store/docker-compose.prod.yml exec web python manage.py createsuperuser
```

### Update application
```bash
cd /opt/arduino-store
git pull origin main
docker-compose restart web
```

### Restart application
```bash
docker-compose -f /opt/arduino-store/docker-compose.prod.yml restart
```

### Database migrations
```bash
docker-compose -f /opt/arduino-store/docker-compose.prod.yml exec web python manage.py migrate
```

### Collect static files
```bash
docker-compose -f /opt/arduino-store/docker-compose.prod.yml exec web python manage.py collectstatic --noinput
```

### View SSL certificate status
```bash
sudo certbot certificates
```

### View Nginx configuration
```bash
sudo cat /etc/nginx/sites-available/arduino-store
```

---

## 💾 Required Environment Variables

```env
# Core Django Settings
DEBUG=False
SECRET_KEY=your-secret-key-here
ALLOWED_HOSTS=your-domain.com,www.your-domain.com

# Database
DB_NAME=arduino_store
DB_USER=arduino_user
DB_PASSWORD=your-secure-password
DB_HOST=db
DB_PORT=5432

# Redis
REDIS_PASSWORD=your-secure-redis-password

# Email
EMAIL_HOST=smtp.gmail.com
EMAIL_PORT=587
EMAIL_USE_TLS=True
EMAIL_HOST_USER=your-email@gmail.com
EMAIL_HOST_PASSWORD=your-app-password

# CORS
CORS_ALLOWED_ORIGINS=https://your-domain.com

# Optional: AWS S3
USE_S3=False
AWS_ACCESS_KEY_ID=your-key
AWS_SECRET_ACCESS_KEY=your-secret
AWS_STORAGE_BUCKET_NAME=your-bucket
```

---

## 🔐 Security Checklist

- [ ] DEBUG=False in production
- [ ] SECRET_KEY is strong and random
- [ ] Passwords are 16+ characters
- [ ] .env file is not committed to Git
- [ ] HTTPS is enforced (HTTP redirects to HTTPS)
- [ ] Firewall rules are restrictive
- [ ] Regular backups are scheduled
- [ ] SSL auto-renewal is enabled
- [ ] Monitoring is configured
- [ ] Regular updates are applied

---

## 📊 Instance Costs (e2-medium)

| Item | Monthly Cost |
|------|--------------|
| Compute | $20-25 |
| Storage (50GB) | $2-3 |
| Network egress | $0-5 |
| **Total** | **~$25-35** |

*Prices may vary by region. Always check Google Cloud billing dashboard.*

---

## 🆘 Emergency Commands

### Stop application immediately
```bash
docker-compose -f /opt/arduino-store/docker-compose.prod.yml down
```

### Check disk space
```bash
df -h
```

### Check memory usage
```bash
free -h
```

### View running containers
```bash
docker ps
```

### Restart Nginx
```bash
sudo systemctl restart nginx
```

### Check Nginx status
```bash
sudo systemctl status nginx
```

### View recent errors
```bash
sudo tail -f /var/log/nginx/error.log
```

### Restart instance from Google Cloud console
```bash
gcloud compute instances restart arduino-store --zone=us-central1-a
```

---

## 📚 Full Documentation

For detailed information, see: `GCP-DEPLOYMENT-GUIDE.md`

---

## 🔗 Useful Links

- Google Cloud Console: https://console.cloud.google.com
- gcloud CLI Docs: https://cloud.google.com/docs/gcloud
- Django Documentation: https://docs.djangoproject.com
- Docker Documentation: https://docs.docker.com
- Let's Encrypt: https://letsencrypt.org
- Nginx Documentation: https://nginx.org

---

## ❓ FAQ

**Q: How long does deployment take?**
A: 10-15 minutes for initial setup, then 2-3 minutes for container startup.

**Q: Can I use a free tier instance?**
A: Yes (e2-micro), but not recommended for production use.

**Q: How do I backup my database?**
A: Use the backup commands in the full deployment guide.

**Q: How do I scale up?**
A: Stop instance → change machine type → restart. See full guide for details.

**Q: Can I use my existing domain?**
A: Yes, just update DNS records to point to your Google Cloud IP.

**Q: Is my data encrypted?**
A: Yes, SSL/TLS encryption is enabled by default. Database and Redis can be configured for additional encryption.

**Q: How much traffic can it handle?**
A: e2-medium handles ~1000 concurrent users. Upgrade machine type for higher loads.

**Q: How do I get support?**
A: Check the troubleshooting section in the full deployment guide or refer to official documentation.

---

**Version:** 1.0 | **Updated:** November 2024
