# Development Setup Guide

## Local Development Environment

### System Requirements

- Python 3.11+
- Node.js 18+
- PostgreSQL 14+ (optional for development, SQLite is fine)
- Git
- Virtual Environment tool (venv)

### Quick Start

#### 1. Clone Repository

```bash
git clone https://github.com/your-username/Arduino_Store.git
cd Arduino_Store
```

#### 2. Setup Python Environment

**Windows (PowerShell):**
```powershell
# Create virtual environment
python -m venv .venv

# Activate virtual environment
.\.venv\Scripts\Activate.ps1

# Install dependencies
pip install -r requirements.txt
```

**macOS/Linux (Bash):**
```bash
# Create virtual environment
python3 -m venv .venv

# Activate virtual environment
source .venv/bin/activate

# Install dependencies
pip install -r requirements.txt
```

#### 3. Setup Node.js

```bash
cd arduino_store

# Install Node dependencies
npm install

# Install Vite globally (optional)
npm install -g vite
```

#### 4. Configure Django

```bash
# Copy environment file
cp arduino_store/.env.example arduino_store/.env

# Edit .env with your settings (use defaults for development)
# nano arduino_store/.env  # or use your editor
```

#### 5. Initialize Database

```bash
cd arduino_store

# Run migrations
python manage.py migrate

# Create superuser
python manage.py createsuperuser

# Create sample data (optional)
python manage.py loaddata initial_data.json
```

#### 6. Collect Static Files

```bash
python manage.py collectstatic --noinput
```

### Running Development Servers

#### Terminal 1: Django Backend

```bash
cd Arduino_Store/arduino_store

# Activate virtual environment (if not already)
source .venv/bin/activate  # macOS/Linux
# .venv\Scripts\Activate.ps1  # Windows

# Start development server
python manage.py runserver 0.0.0.0:8000
```

**Backend will be available at:** http://localhost:8000

#### Terminal 2: Frontend Development

```bash
cd Arduino_Store/arduino_store

# Start Vite development server
npm run dev
```

**Frontend will be available at:** http://localhost:5173

### Access Points

- **Frontend:** http://localhost:5173
- **API:** http://localhost:8000/api
- **Admin Panel:** http://localhost:8000/admin (use superuser credentials)
- **API Docs (Browsable):** http://localhost:8000/api

## Using Docker Compose (Optional)

For easier setup without local PostgreSQL:

```bash
# Start all services
docker-compose up -d

# View logs
docker-compose logs -f web

# Stop services
docker-compose down
```

**Services will be available at:**
- Django: http://localhost:8000
- PostgreSQL: localhost:5432
- Redis: localhost:6379

## Database Management

### Create Migrations

When you modify models:

```bash
cd arduino_store
python manage.py makemigrations store
python manage.py migrate
```

### Database Shell

```bash
python manage.py dbshell
```

### Create Test Data

Create `arduino_store/store/management/commands/create_sample_data.py`:

```python
from django.core.management.base import BaseCommand
from store.models import Category, Product

class Command(BaseCommand):
    def handle(self, *args, **options):
        # Create categories
        electronics = Category.objects.create(
            name="Electronics",
            slug="electronics"
        )
        
        # Create products
        Product.objects.create(
            name="Arduino Uno",
            sku="ARD-UNO-001",
            category=electronics,
            price=24.99,
            stock_quantity=100
        )
```

Then run:
```bash
python manage.py create_sample_data
```

## Frontend Development

### Component Structure

- Location: `static/js/components/`
- Examples: `header.js`, `product-card.js`, `hero.js`

### Creating New Component

```javascript
import { LitElement, html, css } from 'lit';

export class MyComponent extends LitElement {
  static styles = css`
    :host {
      display: block;
    }
    /* Your styles */
  `;

  static properties = {
    name: { type: String },
  };

  render() {
    return html`<div>${this.name}</div>`;
  }
}

customElements.define('my-component', MyComponent);
```

### Building Frontend

```bash
# Development build (with sourcemaps)
npm run build

# Production build (optimized)
npm run build

# Preview build
npm run preview
```

## API Development

### Creating New Endpoint

1. Update `store/models.py` with your model
2. Create serializer in `store/serializers.py`
3. Create viewset in `store/views.py`
4. Add to router in `store/urls.py`

Example:

```python
# serializers.py
class ProductSerializer(serializers.ModelSerializer):
    class Meta:
        model = Product
        fields = '__all__'

# views.py
class ProductViewSet(viewsets.ModelViewSet):
    queryset = Product.objects.all()
    serializer_class = ProductSerializer

# urls.py
router.register(r'products', ProductViewSet)
```

## Testing

### Run Tests

```bash
# Run all tests
python manage.py test

# Run specific app tests
python manage.py test store

# Run with coverage
coverage run --source='.' manage.py test
coverage report
```

### Write Tests

Create `store/tests.py`:

```python
from django.test import TestCase
from store.models import Product, Category

class ProductTestCase(TestCase):
    def setUp(self):
        self.category = Category.objects.create(name="Test")
    
    def test_product_creation(self):
        product = Product.objects.create(
            name="Test Product",
            category=self.category,
            price=19.99
        )
        self.assertEqual(product.name, "Test Product")
```

## Code Quality

### Lint Python Code

```bash
# Install linters
pip install flake8 pylint black

# Check code
flake8 arduino_store/
pylint arduino_store/

# Auto-format
black arduino_store/
```

### Lint Frontend Code

```bash
npm run lint
npm run format
```

## Environment Variables for Development

Create `.env` in `arduino_store/` directory:

```
DEBUG=True
SECRET_KEY=dev-secret-key-change-in-production
ALLOWED_HOSTS=localhost,127.0.0.1
DB_ENGINE=django.db.backends.sqlite3
DB_NAME=db.sqlite3
REDIS_URL=redis://localhost:6379/0
EMAIL_BACKEND=django.core.mail.backends.console.EmailBackend
```

## Common Tasks

### Reset Database

```bash
# Delete database
rm arduino_store/db.sqlite3

# Run migrations
python manage.py migrate

# Create superuser
python manage.py createsuperuser
```

### Clear Cache

```bash
python manage.py shell
>>> from django.core.cache import cache
>>> cache.clear()
```

### Generate Mock Data

```bash
python manage.py shell
>>> from store.models import Category, Product
>>> cat = Category.objects.create(name="Sensors")
>>> Product.objects.create(name="DHT22", category=cat, price=14.99, stock_quantity=50)
```

### Export Data

```bash
python manage.py dumpdata store > data.json
```

### Import Data

```bash
python manage.py loaddata data.json
```

## Debugging

### Django Debug Toolbar

Install for development:

```bash
pip install django-debug-toolbar
```

Add to `settings.py`:

```python
INSTALLED_APPS += ['debug_toolbar']
MIDDLEWARE += ['debug_toolbar.middleware.DebugToolbarMiddleware']
INTERNAL_IPS = ['127.0.0.1']
```

### Browser DevTools

- Use Chrome DevTools for frontend debugging
- Network tab shows API calls
- Console shows JavaScript errors
- Application tab shows local storage

### Python Debugger

```python
import pdb; pdb.set_trace()
```

Or use VS Code debugger with Django extension.

## Git Workflow

```bash
# Create feature branch
git checkout -b feature/my-feature

# Make changes
git add .
git commit -m "feat: add my feature"

# Push to origin
git push origin feature/my-feature

# Create Pull Request on GitHub
# After review, merge to main
```

## Performance Tips

### Frontend
- Use lazy loading for images
- Split components
- Minimize bundle size
- Use production builds

### Backend
- Use database indexes
- Cache frequently accessed data
- Optimize queries with select_related
- Use pagination for large datasets

## Troubleshooting

### Port Already in Use

```bash
# Find and kill process
# Windows
netstat -ano | findstr :8000
taskkill /PID <PID> /F

# macOS/Linux
lsof -i :8000
kill -9 <PID>
```

### Module Not Found

```bash
# Reinstall dependencies
pip install --force-reinstall -r requirements.txt
npm install --force
```

### Database Locked

```bash
# Reset database
python manage.py flush
python manage.py migrate
```

## IDE Setup

### VS Code

Install extensions:
- Python
- Django
- Pylance
- Prettier
- ESLint

Create `.vscode/settings.json`:

```json
{
  "python.linting.enabled": true,
  "python.linting.pylintEnabled": true,
  "python.formatting.provider": "black",
  "[python]": {
    "editor.defaultFormatter": "ms-python.python",
    "editor.formatOnSave": true
  }
}
```

### PyCharm

- Create Django project configuration
- Set Python interpreter to venv
- Enable template language injections
- Configure code style

## Additional Resources

- [Django Docs](https://docs.djangoproject.com/)
- [Django REST Framework](https://www.django-rest-framework.org/)
- [Lit Documentation](https://lit.dev/)
- [Framer Motion Docs](https://www.framer.com/motion/)
- [Vite Docs](https://vitejs.dev/)

---

Happy coding! 🚀
