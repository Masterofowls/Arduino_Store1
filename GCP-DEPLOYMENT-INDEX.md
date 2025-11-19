# Arduino Store - Google Cloud VPS Deployment Package

## 🎯 Quick Navigation

| Document | Purpose | Read Time |
|----------|---------|-----------|
| **[GCP-QUICK-START.md](GCP-QUICK-START.md)** | 5-minute quick start guide | 5 min |
| **[GCP-DEPLOYMENT-GUIDE.md](GCP-DEPLOYMENT-GUIDE.md)** | Complete step-by-step guide | 30 min |
| **[GCP-DEPLOYMENT-SUMMARY.md](GCP-DEPLOYMENT-SUMMARY.md)** | Executive summary & reference | 10 min |

---

## 📦 Included Deployment Scripts

### Setup & Deployment

#### **gcp-setup.sh** - Initialize Google Cloud
Automates the creation of Google Cloud resources:
- Creates Google Cloud project
- Provisions Compute Engine instance (e2-medium)
- Configures firewall rules (HTTP, HTTPS, SSH)
- Returns external IP for DNS configuration

**Usage:**
```bash
bash gcp-setup.sh
# Or with custom parameters
bash gcp-setup.sh arduino-store "Arduino Store" us-central1-a arduino-store e2-medium
```

**Output:** External IP address (save this for domain pointing)

---

#### **gcp-deploy.sh** - Deploy Application
Fully automated deployment including:
- Docker & Docker Compose installation
- Application directory setup
- Docker containers initialization
- Nginx reverse proxy configuration
- Let's Encrypt SSL certificate generation
- Automatic SSL renewal setup

**Usage:**
```bash
sudo bash gcp-deploy.sh
# Enter domain when prompted
```

**Time:** ~15 minutes

---

#### **gcp-startup.sh** - Quick Startup
Simplified startup script for rapid deployment on new instances.

**Usage:**
```bash
bash gcp-startup.sh
```

---

### Monitoring & Validation

#### **gcp-health-check.sh** - Health Monitoring
Comprehensive health checks including:
- Docker container status
- Application response verification
- System resource monitoring (CPU, memory, disk)
- Database connectivity check
- Redis cache status
- SSL certificate validity
- Error log analysis
- Backup status verification

**Usage:**
```bash
bash gcp-health-check.sh
```

**Recommendation:** Schedule with cron for hourly checks
```bash
0 * * * * /opt/arduino-store/gcp-health-check.sh
```

---

#### **gcp-validate-deployment.sh** - Post-Deployment Validation
Validates all aspects of the deployment:
- Directory structure
- Docker installation
- Container status
- Application response
- HTTP/HTTPS connectivity
- Nginx configuration
- SSL certificate setup
- Database migrations
- Static files
- Environment variables
- System resources

**Usage:**
```bash
bash gcp-validate-deployment.sh
```

**Run after:** Initial deployment or updates

---

## 🐳 Docker Configuration

### **docker-compose.prod.yml** - Production Setup
Production-ready Docker Compose configuration with:
- PostgreSQL database container
- Redis cache container
- Django application (Gunicorn)
- Celery worker (optional)
- Celery Beat scheduler (optional)
- Health checks
- Resource limits
- Volume management

**Features:**
✓ Auto-restart on failure
✓ Health monitoring
✓ CPU & memory limits
✓ Persistent data volumes
✓ Container networking

---

## ⚙️ Configuration Files

### **.env.production** - Environment Template
Production environment variables template containing:
- Django security settings
- Database configuration
- Redis settings
- Email SMTP configuration
- CORS settings
- Optional AWS S3 configuration

**Important:** Copy to `.env` and fill in production values before deployment

```bash
cp .env.production .env
nano .env  # Edit with your values
```

---

## 📊 Deployment Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Your Domain (HTTPS)                      │
│              https://your-domain.com                        │
└────────────────────────────┬────────────────────────────────┘
                             │
                ┌────────────▼──────────────┐
                │  Google Cloud VPS         │
                │  Ubuntu 22.04 LTS         │
                │  35.192.123.45            │
                └────────────┬──────────────┘
                             │
         ┌───────────────────┼───────────────────┐
         │                   │                   │
    ┌────▼─────┐      ┌──────▼──────┐    ┌─────▼──────┐
    │  Nginx   │      │   Docker    │    │ Certbot    │
    │  Port 443│      │ Compose     │    │ SSL        │
    │ Reverse  │      │             │    │            │
    │ Proxy    │      └──────┬──────┘    └────────────┘
    └────┬─────┘             │
         │       ┌───────────┼───────────┐
         │       │           │           │
    ┌────▼───────▼─┐  ┌──────▼────┐  ┌──▼────────┐
    │  Gunicorn    │  │PostgreSQL │  │  Redis   │
    │  Django      │  │  Database │  │  Cache   │
    │  Port 8000   │  │  Port 5432│  │ Port 6379│
    └──────────────┘  └───────────┘  └──────────┘
```

---

## 🚀 Deployment Steps Summary

### Step 1: Preparation (10 min)
```bash
# Clone repository
git clone https://github.com/your-username/Arduino_Store.git
cd Arduino_Store

# Make scripts executable
chmod +x gcp-*.sh

# Install gcloud CLI if needed
# https://cloud.google.com/sdk/docs/install

# Authenticate
gcloud auth login
```

### Step 2: Create Google Cloud Resources (5 min)
```bash
bash gcp-setup.sh
# Save the External IP shown
```

### Step 3: Configure Domain (5 min)
Log into your domain registrar and add A records:
```
@ (root)    → YOUR_EXTERNAL_IP
www         → YOUR_EXTERNAL_IP
```

### Step 4: Deploy Application (20 min)
```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Clone and configure
git clone https://github.com/your-username/Arduino_Store.git
cd Arduino_Store
cp .env.production .env
nano .env  # Edit with production values

# Deploy
sudo bash gcp-deploy.sh
# Enter your domain when prompted
```

### Step 5: Verify (5 min)
```bash
# Wait 2-3 minutes for containers
# Visit https://your-domain.com
# Create admin user
docker-compose exec web python manage.py createsuperuser
```

---

## 📋 Pre-Deployment Checklist

Before starting deployment:

- [ ] Google Cloud account created and verified
- [ ] Project created and billing enabled
- [ ] Domain name purchased
- [ ] Domain registrar login credentials available
- [ ] GitHub repository ready with code pushed
- [ ] Generated SECRET_KEY (using openssl rand -base64 50)
- [ ] Database password created (16+ characters)
- [ ] Redis password created (16+ characters)
- [ ] Email SMTP credentials ready
- [ ] Updated .env.production template with production values
- [ ] Added .env to .gitignore
- [ ] gcloud CLI installed
- [ ] All scripts made executable (chmod +x gcp-*.sh)

---

## 🔧 Configuration Quick Reference

### Most Important Settings

```env
# REQUIRED
DEBUG=False
SECRET_KEY=<your-random-generated-key>
ALLOWED_HOSTS=your-domain.com,www.your-domain.com
DB_PASSWORD=<secure-password>
REDIS_PASSWORD=<secure-password>

# RECOMMENDED
EMAIL_HOST_USER=your-email@gmail.com
EMAIL_HOST_PASSWORD=<gmail-app-specific-password>

# OPTIONAL
USE_S3=False
```

---

## 🆘 Common Issues & Solutions

### Issue: Domain doesn't resolve

**Solution:**
1. Wait 5-15 minutes for DNS propagation
2. Verify A records in domain registrar
3. Clear DNS cache: `ipconfig /flushdns` (Windows)

### Issue: SSL certificate fails

**Solution:**
```bash
# Manual certificate request
sudo certbot certonly --standalone -d your-domain.com
```

### Issue: Application won't start

**Solution:**
```bash
# Check logs
docker-compose logs web

# Check .env file
cat .env | head -20

# Rebuild containers
docker-compose build --no-cache
```

### Issue: Static files not loading

**Solution:**
```bash
# Collect static files
docker-compose exec web python manage.py collectstatic --noinput --clear

# Restart Nginx
sudo systemctl restart nginx
```

---

## 📚 Documentation Files

### Full Guides
- **GCP-DEPLOYMENT-GUIDE.md** - Complete reference with:
  - Architecture overview
  - Detailed step-by-step instructions
  - Configuration explanations
  - Troubleshooting section
  - Security best practices
  - Command reference
  - FAQ section

### Quick References
- **GCP-QUICK-START.md** - Quick reference with:
  - 5-minute quick start
  - Common commands
  - Configuration checklist
  - Emergency commands
  - FAQ

### Executive Summary
- **GCP-DEPLOYMENT-SUMMARY.md** - Package overview with:
  - File descriptions
  - Deployment workflow
  - Pre-deployment checklist
  - Configuration guide
  - Instance types & costs
  - Security checklist

---

## 💾 Backup & Disaster Recovery

### Automated Daily Backups
Created during deployment, runs at 2 AM:
```bash
/opt/backups/arduino_store_YYYYMMDD_HHMMSS.sql.gz
```

### Manual Backup
```bash
docker-compose exec -T db pg_dump -U arduino_user arduino_store | \
  gzip > /opt/backups/backup_$(date +%Y%m%d_%H%M%S).sql.gz
```

### Restore Backup
```bash
gunzip -c backup_file.sql.gz | \
  docker-compose exec -T db psql -U arduino_user arduino_store
```

---

## 🔒 Security Highlights

✓ HTTPS enforced (HTTP → HTTPS redirect)
✓ SSL certificates auto-renewing (Let's Encrypt)
✓ Django security middleware enabled
✓ CORS restricted to your domain
✓ Strong password requirements (16+ characters)
✓ Environment variables not in version control
✓ Database and Redis authentication enabled
✓ Firewall rules configured
✓ Regular automated backups
✓ System updates scheduled

---

## 📊 Monitoring & Maintenance

### Daily
```bash
docker ps  # Check containers running
```

### Weekly
```bash
bash gcp-health-check.sh  # Full health check
```

### Monthly
```bash
sudo apt update && sudo apt upgrade -y  # System updates
ls -lh /opt/backups/  # Verify backups
```

### Quarterly
```bash
# Review firewall rules
gcloud compute firewall-rules list

# Check SSL certificate status
sudo certbot certificates
```

---

## 🎯 Next Steps

1. **Immediate (Now):**
   - Read GCP-QUICK-START.md
   - Prepare environment variables

2. **Phase 1 (Next):**
   - Run gcp-setup.sh
   - Point domain to external IP
   - Wait for DNS propagation

3. **Phase 2 (After DNS):**
   - SSH into instance
   - Run gcp-deploy.sh
   - Create admin user

4. **Phase 3 (Verification):**
   - Run gcp-validate-deployment.sh
   - Test application
   - Configure monitoring

5. **Ongoing:**
   - Run gcp-health-check.sh weekly
   - Monitor logs and errors
   - Apply security updates
   - Verify backups

---

## 📞 Support Resources

| Resource | URL |
|----------|-----|
| Google Cloud Docs | https://cloud.google.com/docs |
| Google Cloud CLI | https://cloud.google.com/docs/gcloud |
| Docker Docs | https://docs.docker.com |
| Django Docs | https://docs.djangoproject.com |
| Nginx Docs | https://nginx.org/en/docs/ |
| Let's Encrypt | https://letsencrypt.org |
| Certbot | https://certbot.eff.org |

---

## 📝 Version Info

- **Package Version:** 1.0
- **Created:** November 2024
- **For:** Django 4.2.7+
- **Python:** 3.11+
- **Container OS:** Ubuntu 22.04 LTS
- **Database:** PostgreSQL 15
- **Cache:** Redis 7

---

## 🎓 Learning Resources

After deployment, you might want to explore:

1. **Google Cloud:**
   - Creating additional instances
   - Setting up load balancers
   - Using Cloud Storage for backups
   - Setting up Cloud Monitoring

2. **Docker:**
   - Custom Dockerfile optimization
   - Docker networking
   - Multi-stage builds
   - Container security

3. **Django Production:**
   - Celery task queuing
   - Caching strategies
   - Database optimization
   - Static file CDN integration

4. **DevOps:**
   - Infrastructure as Code (Terraform)
   - CI/CD pipelines (GitHub Actions)
   - Container orchestration (Kubernetes)
   - Monitoring & alerting (Prometheus)

---

## ✅ Deployment Checklist

**Before Running gcp-setup.sh:**
- [ ] Google Cloud CLI installed
- [ ] Authenticated with gcloud auth login
- [ ] All scripts in repository

**Before Running gcp-deploy.sh:**
- [ ] Deployment directory created
- [ ] Repository cloned
- [ ] .env file configured with production values
- [ ] Domain DNS records created and propagated

**After Deployment:**
- [ ] Application accessible at https://domain.com
- [ ] Admin panel accessible at https://domain.com/admin
- [ ] Admin user created
- [ ] SSL certificate valid
- [ ] Backups scheduled
- [ ] Monitoring enabled
- [ ] Health checks passing

---

**Ready to deploy? Start with:**

## 🚀 **[GCP-QUICK-START.md](GCP-QUICK-START.md)**

or for detailed information:

## 📖 **[GCP-DEPLOYMENT-GUIDE.md](GCP-DEPLOYMENT-GUIDE.md)**

---

**Questions? Check:**
- GCP-DEPLOYMENT-GUIDE.md § Troubleshooting
- GCP-QUICK-START.md § FAQ
- Individual script comments for command-specific help

**Happy Deploying!** 🎉
