# Arduino Store - System Architecture & Deployment Diagram

## 🏗️ System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                        END USERS (Browser)                   │
│              (Desktop, Tablet, Mobile - Responsive)          │
└──────────────────────────────┬──────────────────────────────┘
                               │
                    HTTP/HTTPS (Port 443)
                               │
        ┌──────────────────────▼──────────────────────┐
        │         Nginx Reverse Proxy                 │
        │  (Gzip, Caching, SSL/TLS, Security Headers)│
        │  (Rate Limiting, Load Balancing)           │
        └──────────────────────┬──────────────────────┘
                               │
                    localhost:8000 (internal)
                               │
        ┌──────────────────────▼──────────────────────┐
        │    Gunicorn WSGI Server                     │
        │    (3 Worker Processes)                     │
        │    (Process Management: Supervisor)         │
        └──────────────────────┬──────────────────────┘
                               │
        ┌──────────────────────▼──────────────────────┐
        │    Django Application                      │
        ├─────────────────────────────────────────────┤
        │  • URL Routing                              │
        │  • Views & ViewSets (DRF)                   │
        │  • Serializers                              │
        │  • Models & ORM                             │
        │  • Authentication & Authorization           │
        │  • Error Handling & Logging                 │
        └────────┬─────────────────────┬──────────────┘
                 │                     │
        ┌────────▼──────┐   ┌──────────▼────────┐
        │  PostgreSQL   │   │  Redis Cache      │
        │  (Database)   │   │  (Session/Cache)  │
        │               │   │                   │
        │ • Products    │   │ • Cache Data      │
        │ • Categories  │   │ • Sessions        │
        │ • Reviews     │   │ • Task Queue      │
        │ • Orders      │   │                   │
        │ • Users       │   │                   │
        └───────────────┘   └───────────────────┘
```

---

## 🎨 Frontend Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                   Browser Application                        │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              Web Components (Lit-HTML)              │    │
│  ├─────────────────────────────────────────────────────┤    │
│  │  ┌────────────┐  ┌────────────┐  ┌────────────┐    │    │
│  │  │  Header    │  │  Hero      │  │  Product   │    │    │
│  │  │  Component │  │  Section   │  │  Grid      │    │    │
│  │  └────────────┘  └────────────┘  └────────────┘    │    │
│  │                                                      │    │
│  │  ┌────────────┐  ┌────────────┐  ┌────────────┐    │    │
│  │  │  Product   │  │  Cart      │  │  Footer    │    │    │
│  │  │  Card      │  │  Modal     │  │  Component │    │    │
│  │  └────────────┘  └────────────┘  └────────────┘    │    │
│  └─────────────────────────────────────────────────────┘    │
│                         │                                    │
│  ┌──────────────────────▼──────────────────────────────┐    │
│  │      State Management (Zustand)                     │    │
│  │  ┌────────────────────────────────────────────┐    │    │
│  │  │ • Cart State    • User Authentication      │    │    │
│  │  │ • UI State      • Notifications            │    │    │
│  │  └────────────────────────────────────────────┘    │    │
│  └──────────────────────┬───────────────────────────┬──┘    │
│                         │                           │        │
│  ┌──────────────────────▼──┐  ┌──────────────────────▼─┐   │
│  │   API Service (Axios)   │  │   Framer Motion       │   │
│  │                         │  │   • Animations        │   │
│  │ • Products API          │  │   • Transitions       │   │
│  │ • Cart API              │  │   • Page Effects      │   │
│  │ • Orders API            │  │   • Micro-interaction │   │
│  │ • Auth API              │  │                       │   │
│  └────────────────┬────────┘  └───────────────────────┘   │
│                   │                                        │
└───────────────────┼────────────────────────────────────────┘
                    │
            ┌───────▼────────┐
            │  Vite Build    │
            │  • Code Split  │
            │  • Minify      │
            │  • Optimize    │
            └────────────────┘
```

---

## 📦 Data Flow

### User Flow
```
1. User visits website
   ↓
2. Frontend loads (index.html)
   ↓
3. Components render with Lit-HTML
   ↓
4. Fetch products from API
   ↓
5. Display products with animations
   ↓
6. User filters/searches
   ↓
7. Add to cart (Zustand state)
   ↓
8. Checkout (API call)
   ↓
9. Order created
   ↓
10. Order confirmation
```

### API Request Flow
```
1. Frontend (Axios)
   ↓
2. Nginx (Reverse Proxy)
   ↓
3. Gunicorn (WSGI)
   ↓
4. Django Views/ViewSets
   ↓
5. Serializers (DRF)
   ↓
6. Models (ORM)
   ↓
7. PostgreSQL (Database)
   ↓
8. Redis Cache (Optional)
   ↓
9. Response back through chain
```

---

## 🌐 Deployment Architecture (Google Cloud)

```
┌────────────────────────────────────────────────────────┐
│         Internet & Domain (arduino-store.com)          │
│             DNS Resolution to VPS IP                   │
└────────────┬─────────────────────────────────────────┘
             │
┌────────────▼─────────────────────────────────────────┐
│      Google Cloud Firewall                            │
│  • Allow Port 80 (HTTP)                               │
│  • Allow Port 443 (HTTPS)                             │
│  • Allow Port 22 (SSH)                                │
└────────────┬─────────────────────────────────────────┘
             │
┌────────────▼─────────────────────────────────────────┐
│    Google Cloud Compute Engine Instance               │
│    (Ubuntu 22.04 LTS - 2 CPU, 4GB RAM, 30GB SSD)     │
├──────────────────────────────────────────────────────┤
│                                                       │
│  ┌────────────────────────────────────────────────┐ │
│  │  Nginx (Port 80 → 443, Reverse Proxy)          │ │
│  └────────────┬─────────────────────────────────┘ │
│               │                                    │
│  ┌────────────▼─────────────────────────────────┐ │
│  │  Let's Encrypt SSL/TLS Certificates           │ │
│  │  (Auto Renewal via Certbot)                   │ │
│  └────────────┬─────────────────────────────────┘ │
│               │                                    │
│  ┌────────────▼─────────────────────────────────┐ │
│  │  Supervisor (Process Manager)                │ │
│  │  • Gunicorn Django App                       │ │
│  │  • Celery Worker (async tasks)               │ │
│  │  • Celery Beat (scheduled tasks)             │ │
│  └────────────┬─────────────────────────────────┘ │
│               │                                    │
│  ┌────────────▼──────────┬──────────────────────┐ │
│  │                       │                      │ │
│  │  ┌──────────────┐  ┌──▼────────────┐        │ │
│  │  │ Django App   │  │  PostgreSQL   │        │ │
│  │  │              │  │  Database     │        │ │
│  │  └──────────────┘  └───────────────┘        │ │
│  │                                              │ │
│  │  ┌──────────────┐  ┌──────────────┐        │ │
│  │  │  Redis       │  │  Logs        │        │ │
│  │  │  Cache       │  │  Directory   │        │ │
│  │  └──────────────┘  └──────────────┘        │ │
│  │                                              │ │
│  │  ┌──────────────┐  ┌──────────────┐        │ │
│  │  │ Media Files  │  │ Static Files │        │ │
│  │  │ (Uploads)    │  │ (JS, CSS)    │        │ │
│  │  └──────────────┘  └──────────────┘        │ │
│  │                                              │ │
│  └──────────────────────────────────────────────┘ │
│                                                    │
└────────────────────────────────────────────────────┘
```

---

## 🔄 CI/CD Pipeline (Ready for Implementation)

```
┌─────────────────┐
│   Git Push      │
│   to GitHub     │
└────────┬────────┘
         │
┌────────▼──────────────┐
│  GitHub Actions       │
│  (CI Pipeline)        │
├───────────────────────┤
│ • Lint & Format       │
│ • Run Unit Tests      │
│ • Run Integration     │
│ • Build Frontend      │
│ • Security Checks     │
└────────┬──────────────┘
         │
    ┌────▼────┐
    │  Pass?  │
    └─┬────┬──┘
      │    │
     No    Yes
      │    │
      │    └──────────────────┐
      │                       │
      │     ┌─────────────────▼──────┐
      │     │  Deploy to Staging     │
      │     │  (Test Environment)    │
      │     └──────────┬──────────────┘
      │                │
      │     ┌──────────▼─────────┐
      │     │  Run E2E Tests     │
      │     └──────────┬─────────┘
      │                │
      │     ┌──────────▼─────────┐
      │     │  Manual Review    │
      │     └──────────┬─────────┘
      │                │
      │     ┌──────────▼──────────┐
      │     │ Deploy to          │
      │     │ Production         │
      │     └────────────────────┘
      │
      └──────────► Notify Team
                   (Slack/Email)
```

---

## 📊 Monitoring & Logging Stack

```
┌──────────────────────────────────────────────────┐
│         Application Metrics                      │
├──────────────────────────────────────────────────┤
│  • Request Rate            • Response Time       │
│  • Error Rate              • Database Queries    │
│  • Cache Hit Rate          • API Latency        │
└──────────────┬───────────────────────────────────┘
               │
    ┌──────────┴──────────┬──────────┐
    │                     │          │
┌───▼───────┐  ┌────────┐  │  ┌────┐ │
│ Sentry    │  │  Cloud │  │  │App│ │
│(Errors)   │  │ Monitor│  │  │Log│ │
└───────────┘  └────────┘  │  └────┘ │
                           │         │
                    ┌──────▼─────┐
                    │  Alerting  │
                    │   System   │
                    └────────────┘
```

---

## 🔐 Security Layers

```
┌────────────────────────────────────────┐
│     User Request                       │
└────────────┬─────────────────────────┘
             │
┌────────────▼──────────────────────────┐
│  1. SSL/TLS Encryption                │
│     (Let's Encrypt HTTPS)             │
└────────────┬──────────────────────────┘
             │
┌────────────▼──────────────────────────┐
│  2. Nginx Security Headers            │
│     (HSTS, X-Frame-Options, CSP)      │
└────────────┬──────────────────────────┘
             │
┌────────────▼──────────────────────────┐
│  3. Rate Limiting                     │
│     (10 requests/second API)          │
└────────────┬──────────────────────────┘
             │
┌────────────▼──────────────────────────┐
│  4. CSRF Protection                   │
│     (Django middleware)                │
└────────────┬──────────────────────────┘
             │
┌────────────▼──────────────────────────┐
│  5. Authentication                    │
│     (Token/Session based)              │
└────────────┬──────────────────────────┘
             │
┌────────────▼──────────────────────────┐
│  6. Authorization                     │
│     (Permission checks)                │
└────────────┬──────────────────────────┘
             │
┌────────────▼──────────────────────────┐
│  7. Input Validation                  │
│     (Serializer validation)            │
└────────────┬──────────────────────────┘
             │
┌────────────▼──────────────────────────┐
│  8. SQL Injection Prevention           │
│     (ORM queries)                      │
└────────────┬──────────────────────────┘
             │
┌────────────▼──────────────────────────┐
│  9. XSS Prevention                    │
│     (Template escaping)                │
└────────────┬──────────────────────────┘
             │
┌────────────▼──────────────────────────┐
│  10. Environment Secrets               │
│      (.env file)                       │
└────────────────────────────────────────┘
```

---

## 📈 Scaling Architecture (Future)

```
┌─────────────────────────────────────────────────┐
│            Load Balancer (Google Cloud)          │
└─────────────────────────────────────────────────┘
                      │
        ┌─────────────┼─────────────┐
        │             │             │
┌───────▼────┐  ┌────▼──────┐ ┌────▼──────┐
│   App 1    │  │   App 2   │ │   App 3   │
│ (Gunicorn) │  │(Gunicorn) │ │(Gunicorn) │
└────────────┘  └───────────┘ └───────────┘
        │             │             │
        └─────────────┼─────────────┘
                      │
        ┌─────────────┼─────────────┐
        │             │             │
┌───────▼────────┐    │    ┌────────▼──────┐
│ PostgreSQL     │    │    │  Read Replicas│
│ (Primary)      │    │    │  (for scaling)│
└────────────────┘    │    └───────────────┘
                      │
        ┌─────────────▼─────────────┐
        │    Redis Cluster          │
        │  (Distributed Caching)    │
        └───────────────────────────┘
```

---

## 🎯 Performance Optimization Flow

```
┌──────────────────────────┐
│  Request Received        │
└──────────┬───────────────┘
           │
┌──────────▼───────────────┐
│  1. Check Cache          │
│     (Redis/Browser)      │
└──────────┬───────────────┘
           │
     ┌─────┴──────┐
     │            │
  Cache      ┌────▼──────────┐
  Hit        │ 2. Gzip       │
  Return     │    Compression│
  Cached     └────┬──────────┘
             │
        ┌────▼──────────┐
        │ 3. Database   │
        │    Query      │
        │ Optimization  │
        └────┬──────────┘
             │
        ┌────▼──────────┐
        │ 4. Serialize  │
        │    Data       │
        └────┬──────────┘
             │
        ┌────▼──────────┐
        │ 5. Cache      │
        │    Response   │
        └────┬──────────┘
             │
        ┌────▼──────────┐
        │ 6. Send to    │
        │    Client     │
        └────────────────┘
```

---

## 📚 Integration Points

```
┌────────────────────────────────────────┐
│      Arduino Store                     │
├────────────────────────────────────────┤
│                                        │
│  ┌─────────────────────────────────┐  │
│  │ Payment Gateway (Stripe/PayPal) │  │
│  └─────────────────────────────────┘  │
│                                        │
│  ┌─────────────────────────────────┐  │
│  │ Email Service (SendGrid/Mailgun)│  │
│  └─────────────────────────────────┘  │
│                                        │
│  ┌─────────────────────────────────┐  │
│  │ SMS Service (Twilio)            │  │
│  └─────────────────────────────────┘  │
│                                        │
│  ┌─────────────────────────────────┐  │
│  │ Error Tracking (Sentry)         │  │
│  └─────────────────────────────────┘  │
│                                        │
│  ┌─────────────────────────────────┐  │
│  │ Analytics (Google Analytics)    │  │
│  └─────────────────────────────────┘  │
│                                        │
│  ┌─────────────────────────────────┐  │
│  │ CDN (Cloud CDN/Cloudflare)      │  │
│  └─────────────────────────────────┘  │
│                                        │
└────────────────────────────────────────┘
```

---

## 🚀 Ready to Deploy!

This complete architecture is **production-ready** and supports:
- ✅ High traffic (with scaling)
- ✅ Multiple concurrent users
- ✅ Secure transactions
- ✅ Fast performance
- ✅ Reliable backups
- ✅ Easy monitoring
- ✅ Horizontal scaling
- ✅ Disaster recovery

---

**Architecture Designed for Scale & Security! 🏗️⚡**
