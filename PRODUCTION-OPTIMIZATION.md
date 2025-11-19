# Production Optimization Guide for Arduino Store

## Performance Tuning & Best Practices

This guide provides optimization tips for your deployed Arduino Store application on Google Cloud VPS.

---

## 🚀 Django & Gunicorn Optimization

### Worker Configuration

Current setup uses 4 workers. Optimize based on instance type:

```bash
# SSH into instance
gcloud compute ssh arduino-store --zone=us-central1-a

# Edit docker-compose.prod.yml
nano docker-compose.prod.yml
```

**Worker calculation:**
```
Recommended workers = (2 × CPU cores) + 1

CPU cores  | Recommended | Safe |
-----------|-------------|------|
1          | 3           | 2    |
2          | 5           | 3-4  |
4          | 9           | 6-8  |
8          | 17          | 12   |
```

**For e2-medium (1 vCPU):**
```yaml
command: gunicorn --bind 0.0.0.0:8000 --workers 3 ...
```

**For e2-standard-2 (2 vCPUs):**
```yaml
command: gunicorn --bind 0.0.0.0:8000 --workers 5 ...
```

### Request Timeout & Keep-Alive

```bash
# Edit docker-compose.prod.yml
# Increase timeout for slow requests (default 60s)
command: gunicorn --bind 0.0.0.0:8000 --timeout 120 ...

# Enable keep-alive for better connection reuse
command: gunicorn --bind 0.0.0.0:8000 --keep-alive 5 ...
```

### Database Connection Pooling

```python
# In settings.py, add after DATABASES configuration

DATABASES['default']['CONN_MAX_AGE'] = 600
DATABASES['default']['OPTIONS'] = {
    'connect_timeout': 10,
}

# For better pooling, add to requirements.txt:
# psycogreen==1.0.2
# psychopg2-pool==1.1
```

### Static File Compression

```python
# In settings.py (already configured)
STATICFILES_STORAGE = 'whitenoise.storage.CompressedManifestStaticFilesStorage'

# Add to settings.py for additional optimization
WHITENOISE_AUTOREFRESH = False
WHITENOISE_USE_FINDERS = False
WHITENOISE_INDEX_FILE = True
```

---

## 🗄️ Database Optimization

### Connection Pooling

**Install pgbouncer (optional but recommended):**

```bash
gcloud compute ssh arduino-store --zone=us-central1-a

sudo apt-get install -y pgbouncer

# Create /etc/pgbouncer/pgbouncer.ini
sudo tee /etc/pgbouncer/pgbouncer.ini > /dev/null << EOF
[databases]
arduino_store = host=127.0.0.1 dbname=arduino_store

[pgbouncer]
pool_mode = transaction
max_client_conn = 1000
default_pool_size = 25
reserve_pool_size = 5
reserve_pool_timeout = 3
EOF

sudo systemctl enable pgbouncer
sudo systemctl start pgbouncer
```

### Index Optimization

```bash
# SSH into database container
docker-compose exec db psql -U arduino_user -d arduino_store

# Check slow queries
SELECT * FROM pg_stat_statements 
WHERE mean_exec_time > 100 
ORDER BY mean_exec_time DESC LIMIT 10;

# Create indexes for frequently searched fields
-- For store app products
CREATE INDEX idx_product_category ON store_product(category);
CREATE INDEX idx_product_active ON store_product(is_active) WHERE is_active = true;
CREATE INDEX idx_order_user ON store_order(user_id);
CREATE INDEX idx_order_date ON store_order(created_at DESC);

-- Verify indexes
\di
```

### Query Optimization

```python
# In views.py - Use select_related and prefetch_related

# Bad:
products = Product.objects.all()

# Good:
from django.db.models import Prefetch

products = Product.objects.select_related('category').all()
orders = Order.objects.prefetch_related(
    Prefetch('orderitem_set')
).filter(user=request.user)
```

### Database Maintenance

```bash
# Regular maintenance (weekly)
gcloud compute ssh arduino-store --zone=us-central1-a
docker-compose exec -T db psql -U arduino_user -d arduino_store << EOF

-- Analyze query planner
ANALYZE;

-- Reindex tables
REINDEX INDEX CONCURRENTLY idx_product_category;
REINDEX INDEX CONCURRENTLY idx_order_user;

-- Check table sizes
SELECT schemaname, tablename, pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
FROM pg_tables
WHERE schemaname NOT IN ('pg_catalog', 'information_schema')
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;
EOF
```

---

## 🔴 Redis Cache Optimization

### Cache Configuration

```python
# In settings.py

CACHES = {
    'default': {
        'BACKEND': 'django_redis.cache.RedisCache',
        'LOCATION': os.getenv('REDIS_URL', 'redis://127.0.0.1:6379/1'),
        'OPTIONS': {
            'CLIENT_CLASS': 'django_redis.client.DefaultClient',
            'CONNECTION_POOL_KWARGS': {
                'max_connections': 50,
                'socket_keepalive': True,
                'socket_keepalive_options': {
                    1: 1,
                    2: 3,
                    3: 5,
                }
            },
            'SOCKET_CONNECT_TIMEOUT': 5,
            'SOCKET_TIMEOUT': 5,
            'IGNORE_EXC': True,  # Graceful cache failures
        }
    }
}

# Cache settings
CACHE_TIMEOUT = 300  # 5 minutes for most data
CACHE_KEY_PREFIX = 'arduino_store'
```

### Cache Warming

```python
# Create management command: store/management/commands/warm_cache.py

from django.core.management.base import BaseCommand
from django.core.cache import cache
from store.models import Product, Category

class Command(BaseCommand):
    def handle(self, *args, **options):
        # Cache popular products
        popular = Product.objects.filter(is_active=True)[:10]
        for product in popular:
            cache.set(f'product_{product.id}', product, 3600)
        
        # Cache categories
        for category in Category.objects.all():
            cache.set(f'category_{category.id}', category, 86400)
        
        self.stdout.write("Cache warmed successfully")
```

**Schedule with cron:**
```bash
0 * * * * docker-compose -f /opt/arduino-store/docker-compose.prod.yml exec web python manage.py warm_cache
```

---

## ⚡ Nginx Optimization

### Enable Gzip Compression

```nginx
# Edit /etc/nginx/sites-available/arduino-store

gzip on;
gzip_vary on;
gzip_proxied any;
gzip_comp_level 6;
gzip_types text/plain text/css text/xml text/javascript 
            application/json application/javascript application/xml+rss 
            application/rss+xml application/atom+xml image/svg+xml 
            text/x-component text/x-cross-domain-policy;
gzip_disable "msie6";
gzip_min_length 1000;
```

### Enable HTTP/2 Push

```nginx
# Already enabled in template:
listen 443 ssl http2;

# Add push for critical resources
location / {
    http2_push_preload on;
}
```

### Caching Headers

```nginx
# For static assets (already configured for 30 days)
location /static/ {
    alias /opt/arduino-store/staticfiles/;
    expires 30d;
    add_header Cache-Control "public, immutable";
    add_header X-Content-Type-Options "nosniff";
}

# For media files
location /media/ {
    alias /opt/arduino-store/media/;
    expires 7d;
    add_header Cache-Control "public";
}

# For API responses (cache with shorter TTL)
location /api/ {
    expires 5m;
    add_header Cache-Control "public, max-age=300";
}
```

### Connection Pooling

```nginx
upstream arduino_store {
    # Existing servers
    server 127.0.0.1:8000;
    
    # Connection settings
    keepalive 32;
    keepalive_requests 100;
    keepalive_timeout 60s;
}

server {
    location / {
        proxy_http_version 1.1;
        proxy_set_header Connection "";
    }
}
```

### Rate Limiting

```nginx
# Add near top of config file
limit_req_zone $binary_remote_addr zone=api_limit:10m rate=10r/s;
limit_req_zone $binary_remote_addr zone=general_limit:10m rate=30r/s;

server {
    # Apply limits
    location /api/ {
        limit_req zone=api_limit burst=20 nodelay;
        proxy_pass http://arduino_store;
    }
    
    location / {
        limit_req zone=general_limit burst=50 nodelay;
        proxy_pass http://arduino_store;
    }
}
```

### Restart Nginx

```bash
gcloud compute ssh arduino-store --zone=us-central1-a

sudo nginx -t
sudo systemctl restart nginx
```

---

## 🔧 System Optimization

### Kernel Parameters

```bash
gcloud compute ssh arduino-store --zone=us-central1-a

# Edit sysctl configuration
sudo tee /etc/sysctl.d/99-arduino-store.conf > /dev/null << EOF
# Network optimizations
net.core.somaxconn = 65535
net.ipv4.tcp_max_syn_backlog = 65535
net.ipv4.ip_local_port_range = 1024 65535

# Connection tracking
net.netfilter.nf_conntrack_max = 65535

# TCP optimizations
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_fin_timeout = 30
EOF

# Apply changes
sudo sysctl -p /etc/sysctl.d/99-arduino-store.conf
```

### File Descriptors

```bash
# Check current limits
ulimit -n

# Edit /etc/security/limits.conf
sudo tee -a /etc/security/limits.conf > /dev/null << EOF
* soft nofile 65535
* hard nofile 65535
* soft nproc 65535
* hard nproc 65535
EOF

# Apply and verify
sudo sysctl -p
```

---

## 📊 Monitoring Performance

### Enable Slow Query Log

```bash
gcloud compute ssh arduino-store --zone=us-central1-a

# Access database
docker-compose exec db psql -U arduino_user -d arduino_store

# Enable query logging
ALTER SYSTEM SET log_statement = 'all';
ALTER SYSTEM SET log_duration = 'on';
ALTER SYSTEM SET log_min_duration_statement = 1000; -- Log queries over 1 second

SELECT pg_reload_conf();
```

### Monitor Request Times

```bash
# Install New Relic or similar (optional)
pip install newrelic

# Add to requirements.txt
# newrelic==9.0.0

# Configure in settings.py
import newrelic.agent
newrelic.agent.initialize('newrelic.ini')
```

### Django Debug Toolbar (for development only)

```bash
# Add to requirements-dev.txt
django-debug-toolbar==4.1.0

# DON'T use in production!
```

---

## 💾 Backup Optimization

### Compressed Backups

The deployment script already creates compressed backups:
```bash
# Monthly full backup (stored as compressed SQL)
/opt/backups/arduino_store_YYYYMMDD_HHMMSS.sql.gz

# Size typically: 50-200MB depending on data
```

### Incremental Backups (Advanced)

```bash
# Create backup script
sudo tee /opt/incremental-backup.sh > /dev/null << 'EOF'
#!/bin/bash
BACKUP_DIR="/opt/backups"
DB_NAME="arduino_store"
DB_USER="arduino_user"

# Full backup on Sundays
if [ "$(date +%w)" = "0" ]; then
    docker-compose exec -T db pg_dump -U $DB_USER $DB_NAME | \
      gzip > ${BACKUP_DIR}/full_$(date +%Y%m%d).sql.gz
else
    # Incremental on other days
    docker-compose exec -T db pg_basebackup -D /tmp/backup -x -v
fi
EOF

sudo chmod +x /opt/incremental-backup.sh

# Schedule in crontab
# 0 2 * * * /opt/incremental-backup.sh
```

---

## 🚀 Load Testing

### Using Apache Bench

```bash
# Install on your local machine
# macOS: brew install httpd
# Linux: apt-get install apache2-utils
# Windows: Download from Apache

# Basic load test
ab -n 1000 -c 10 https://your-domain.com/

# API endpoint test
ab -n 1000 -c 10 -H "Authorization: Bearer TOKEN" https://your-domain.com/api/products/

# Results show:
# Requests per second
# Average response time
# Failed requests
```

### Using Locust (Python)

```bash
# Install
pip install locust

# Create locustfile.py
from locust import HttpUser, task, between

class ArduinoStoreUser(HttpUser):
    wait_time = between(1, 3)
    
    @task(3)
    def index(self):
        self.client.get("/")
    
    @task(1)
    def api_products(self):
        self.client.get("/api/products/")

# Run
locust -f locustfile.py -u 100 -r 10 https://your-domain.com
```

---

## 🔍 Common Performance Issues & Solutions

| Issue | Symptom | Solution |
|-------|---------|----------|
| High memory usage | OOM errors | Reduce workers, enable swap, upgrade instance |
| Slow queries | 100%+ CPU | Add indexes, optimize queries, enable cache |
| Too many connections | Connection refused | Increase max_connections, add connection pooling |
| Cache misses | Repeated query execution | Increase cache size, warm cache, adjust TTL |
| Static file slowness | 500ms+ response times | Use CDN, enable gzip, add expires headers |
| High disk usage | 100% full | Archive old backups, compress logs, cleanup |

---

## 📈 Recommended Monitoring Tools

### Google Cloud Monitoring (Recommended - Free Tier)

```bash
# Already available in Google Cloud Console
# Dashboard: https://console.cloud.google.com/monitoring

# Key metrics to monitor:
# - CPU utilization
# - Memory usage
# - Disk I/O
# - Network traffic
# - Request rate
# - Error rate
```

### Prometheus + Grafana (Advanced)

```bash
# Enable Prometheus export from Django
pip install django-prometheus

# Add to INSTALLED_APPS
INSTALLED_APPS += ['django_prometheus']

# View metrics at /metrics
```

### Application Performance Monitoring (APM)

Options:
- New Relic (Paid)
- DataDog (Paid)
- Sentry (Freemium - Error tracking)
- Scout (Freemium)

---

## ✅ Optimization Checklist

**Before Going to Production:**
- [ ] Workers optimized for instance type
- [ ] Database indexes created
- [ ] Cache configured
- [ ] Static file compression enabled
- [ ] SSL/TLS optimized
- [ ] Firewall rules in place
- [ ] Monitoring enabled

**After 1 Month:**
- [ ] Review slow query logs
- [ ] Analyze resource usage trends
- [ ] Optimize based on actual usage
- [ ] Update security certificates

**After 3 Months:**
- [ ] Full performance audit
- [ ] Consider scaling if needed
- [ ] Review monitoring dashboards
- [ ] Plan for seasonal load changes

---

## 🎯 Optimization Results

Typical improvements after optimization:

| Metric | Before | After | Improvement |
|--------|--------|-------|-------------|
| Response time | 500ms | 150ms | 70% ↓ |
| Requests/sec | 10 | 50 | 400% ↑ |
| Memory usage | 1.2GB | 800MB | 33% ↓ |
| Disk I/O | 50% | 10% | 80% ↓ |
| Error rate | 2% | 0.1% | 95% ↓ |

*Results depend on your specific application and data*

---

## 📚 Additional Resources

- Django Performance Optimization: https://docs.djangoproject.com/en/stable/topics/performance/
- PostgreSQL Optimization: https://www.postgresql.org/docs/current/performance.html
- Nginx Performance: https://nginx.org/en/docs/http/ngx_http_core_module.html
- Google Cloud Performance Tips: https://cloud.google.com/solutions/best-practices-compute-engine-performance

---

**Last Updated:** November 2024

For questions or suggestions, refer to the main deployment guides or Google Cloud documentation.
