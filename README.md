# Arduino Store - Advanced E-Commerce Platform

A modern, high-performance e-commerce platform for Arduino modules and electronics components built with Django, Lit-HTML, and advanced frontend technologies.

## 🌟 Features

### Backend (Django REST API)
- ✅ RESTful API with comprehensive filtering, searching, and sorting
- ✅ Product management with categories and reviews
- ✅ Shopping cart and order management
- ✅ User authentication and authorization
- ✅ PostgreSQL database with optimized queries
- ✅ Redis caching for performance
- ✅ Email notifications
- ✅ Admin dashboard

### Frontend (Modern Web Components)
- ✅ Lit-HTML components for fast rendering
- ✅ Framer Motion animations and transitions
- ✅ Lucide icons integration
- ✅ Google Fonts typography
- ✅ Fully responsive design (mobile-first)
- ✅ Product filtering and search
- ✅ Shopping cart functionality
- ✅ Zustand state management

### Performance & SEO
- ✅ Image lazy loading and optimization
- ✅ Gzip compression
- ✅ Static file caching
- ✅ SEO meta tags and structured data (JSON-LD)
- ✅ Sitemap generation
- ✅ Mobile optimization
- ✅ Core Web Vitals optimization

### Deployment
- ✅ Google Cloud VPS ready
- ✅ Nginx reverse proxy configuration
- ✅ Let's Encrypt SSL/HTTPS
- ✅ Gunicorn WSGI server
- ✅ Supervisor process management
- ✅ Automated backup scripts

## 📋 Project Structure

```
Arduino_Store/
├── arduino_store/                  # Main Django project
│   ├── arduino_store/              # Project settings
│   │   ├── settings.py
│   │   ├── urls.py
│   │   ├── wsgi.py
│   │   └── asgi.py
│   ├── store/                      # Main app
│   │   ├── models.py               # Database models
│   │   ├── views.py                # API views
│   │   ├── serializers.py          # DRF serializers
│   │   ├── admin.py                # Admin configuration
│   │   └── urls.py                 # App URLs
│   ├── static/                     # Static files
│   │   ├── css/
│   │   │   └── base.css            # Base styles
│   │   ├── js/
│   │   │   ├── components/         # Lit-HTML components
│   │   │   ├── api/                # API service
│   │   │   ├── store/              # Zustand state
│   │   │   └── app.js              # Main app entry
│   │   └── fonts/
│   ├── templates/
│   │   └── index.html              # Main template
│   ├── media/                      # User uploads
│   ├── logs/                       # Application logs
│   ├── package.json                # NPM dependencies
│   ├── vite.config.js              # Vite configuration
│   └── manage.py
├── requirements.txt                # Python dependencies
├── deploy.sh                       # Main deployment script
├── deploy-update.sh                # Update deployment
└── README.md
```

## 🚀 Quick Start

### Local Development

1. **Clone and setup:**
```bash
cd Arduino_Store
bash setup-dev.sh
```

2. **Create .env file:**
```bash
cp arduino_store/.env.example arduino_store/.env
```

3. **Run development servers:**

Terminal 1 (Backend):
```bash
source .venv/bin/activate
cd arduino_store
python manage.py runserver
```

Terminal 2 (Frontend):
```bash
cd arduino_store
npm run dev
```

4. **Access the application:**
- Frontend: http://localhost:5173
- API: http://localhost:8000/api
- Admin: http://localhost:8000/admin

### Production Deployment on Google Cloud

1. **Create a Google Cloud VPS instance:**
```bash
# Using gcloud CLI
gcloud compute instances create arduino-store \
  --image=ubuntu-2204-lts \
  --machine-type=e2-medium \
  --zone=us-central1-a \
  --allow-traffic-from-all
```

2. **Connect to your instance:**
```bash
gcloud compute ssh arduino-store --zone=us-central1-a
```

3. **Run deployment script:**
```bash
wget https://your-repo-url/deploy.sh
bash deploy.sh
```

4. **Setup Let's Encrypt SSL:**
```bash
sudo certbot certonly --nginx -d arduino-store.example.com
```

5. **Update DNS records to point to your server IP:**
```
A record: arduino-store.example.com -> YOUR_SERVER_IP
```

## 🗄️ Database Schema

### Models

**Category**
- id (UUID)
- name (CharField)
- slug (SlugField)
- description (TextField)
- image (ImageField)
- is_active (BooleanField)

**Product**
- id (UUID)
- sku (CharField)
- name (CharField)
- category (ForeignKey)
- price, discount_price (DecimalField)
- main_image, gallery_images (ImageField)
- stock_quantity, stock_status (IntegerField, CharField)
- rating, review_count (FloatField, IntegerField)
- technical_specs (JSONField)
- meta_title, meta_description, keywords (CharField/TextField)
- is_active, is_featured (BooleanField)
- views_count (IntegerField)

**Review**
- id (UUID)
- product (ForeignKey)
- user (ForeignKey)
- rating (IntegerField)
- title, content (CharField, TextField)
- is_verified_purchase (BooleanField)
- helpful_count (IntegerField)

**Cart & CartItem**
- Manage user shopping carts with product items

**Order & OrderItem**
- Complete order management with status tracking
- Payment status and transaction IDs
- Shipping and delivery tracking

## 🔌 API Endpoints

### Products
```
GET    /api/products/                 # List products
GET    /api/products/{id}/            # Get product details
GET    /api/products/featured/        # Get featured products
GET    /api/products/best_sellers/    # Get best sellers
POST   /api/products/{id}/add_review/ # Add product review
```

### Categories
```
GET    /api/categories/               # List categories
GET    /api/categories/{id}/          # Get category details
```

### Cart
```
GET    /api/cart/                     # Get user cart
POST   /api/cart/                     # Add item to cart
POST   /api/cart/update_item/         # Update cart item
POST   /api/cart/remove_item/         # Remove item from cart
POST   /api/cart/clear/               # Clear cart
```

### Orders
```
GET    /api/orders/                   # List user orders
GET    /api/orders/{id}/              # Get order details
POST   /api/orders/create_from_cart/  # Create order
POST   /api/orders/{id}/cancel/       # Cancel order
```

## 🎨 Frontend Components

### Lit-HTML Components
- `<arduino-header>` - Navigation header with cart
- `<hero-section>` - Hero banner with CTA
- `<product-card>` - Individual product card
- `<product-grid>` - Product grid with filters
- `<arduino-footer>` - Footer with links

### State Management
Using Zustand for global state:
- Cart state (items, total)
- User authentication
- UI state (modals, notifications)

## 🔒 Security Features

- CSRF protection
- SQL injection prevention with ORM
- XSS protection with template escaping
- CORS configuration
- HTTPS/SSL enforced in production
- Secure password hashing
- Rate limiting ready
- Security headers (HSTS, X-Frame-Options, etc.)

## 📊 Performance Optimization

### Backend
- Database query optimization with select_related, prefetch_related
- Redis caching for frequently accessed data
- Gzip compression for responses
- WhiteNoise for static file serving

### Frontend
- Lazy loading for images
- Code splitting with Vite
- Component-based architecture
- State management optimization
- CSS-in-JS for Lit components

### Deployment
- Nginx caching headers
- Browser caching (30 days for static)
- CDN-ready static file structure
- Compression at Nginx level

## 📱 Responsive Design

The platform is fully responsive across:
- **Mobile** (320px - 640px)
- **Tablet** (641px - 1024px)
- **Desktop** (1025px+)

## 🌍 SEO Optimization

- Meta tags (title, description, keywords)
- Open Graph tags
- Twitter Card metadata
- JSON-LD structured data
- Sitemap support
- Canonical URLs
- Mobile-friendly viewport
- Fast page load times

## 🛠️ Development Tools

```bash
# Run tests
python manage.py test

# Lint frontend
npm run lint

# Format code
npm run format

# Build frontend
npm run build

# Run production build locally
npm run preview
```

## 📦 Dependencies

### Backend
- Django 4.2
- Django REST Framework
- PostgreSQL
- Redis
- Gunicorn
- Celery (for async tasks)

### Frontend
- Lit-HTML
- Framer Motion
- Lucide Icons
- Axios
- Zustand
- Vite

## 🚦 Environment Variables

Create `.env` file with:
```
DEBUG=False
SECRET_KEY=your-secret-key
ALLOWED_HOSTS=arduino-store.example.com
DB_NAME=arduino_store
DB_USER=arduino_user
DB_PASSWORD=secure_password
DB_HOST=localhost
REDIS_URL=redis://localhost:6379/0
```

## 📝 Logging

Logs are stored in `logs/` directory:
- `django.log` - Django application logs
- `gunicorn.log` - Gunicorn server logs
- `access.log` - Nginx access logs
- `error.log` - Nginx error logs

## 🐛 Troubleshooting

### Database Connection Issues
```bash
# Check PostgreSQL is running
sudo systemctl status postgresql

# Verify database credentials
psql -U arduino_user -d arduino_store
```

### Nginx/Gunicorn Issues
```bash
# Check Gunicorn status
sudo supervisorctl status arduino-store

# View Gunicorn logs
tail -f /var/www/arduino-store/logs/gunicorn.log

# Restart Gunicorn
sudo supervisorctl restart arduino-store
```

### SSL Certificate Issues
```bash
# Renew Let's Encrypt certificate
sudo certbot renew

# Check certificate validity
sudo openssl x509 -in /etc/letsencrypt/live/arduino-store.example.com/cert.pem -text -noout
```

## 📞 Support

For issues and questions:
- Check logs in `logs/` directory
- Review Django admin dashboard
- Check Nginx error logs
- Monitor system resources with `htop`

## 📄 License

MIT License - Feel free to use for your projects

## 🎯 Future Enhancements

- [ ] Payment gateway integration (Stripe/PayPal)
- [ ] Email notifications
- [ ] Wishlist functionality
- [ ] User reviews and ratings
- [ ] Advanced search with Elasticsearch
- [ ] Admin analytics dashboard
- [ ] Multi-language support
- [ ] Mobile app (React Native)
- [ ] Real-time notifications with WebSockets
- [ ] Product recommendations with ML

---

**Happy coding! 🚀**
