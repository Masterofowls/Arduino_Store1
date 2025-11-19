#!/bin/bash

# Local development setup script
# Run this on your local machine to set up the development environment

echo "Setting up Arduino Store development environment..."

# Create virtual environment
python3 -m venv .venv

# Activate virtual environment
source .venv/bin/activate  # On Windows: .venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt
npm install

# Setup environment variables
cp .env.example .env

# Run migrations
cd arduino_store
python manage.py migrate

# Create superuser
echo "Creating superuser..."
python manage.py createsuperuser

# Collect static files
python manage.py collectstatic --noinput

echo ""
echo "✓ Development environment setup complete!"
echo ""
echo "To start development servers:"
echo "1. Terminal 1 - Django backend:"
echo "   source .venv/bin/activate"
echo "   cd arduino_store"
echo "   python manage.py runserver"
echo ""
echo "2. Terminal 2 - Frontend (Vite):"
echo "   cd arduino_store"
echo "   npm run dev"
echo ""
