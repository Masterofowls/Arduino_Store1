#!/bin/bash

# Quick deployment update script
# Use this to deploy updates without full reinitialization

VENV_PATH="/var/www/arduino-store/.venv"
PROJECT_DIR="/var/www/arduino-store"
USER="arduinostore"

source $VENV_PATH/bin/activate
cd $PROJECT_DIR

echo "Pulling latest code..."
git pull origin main

echo "Installing/updating dependencies..."
pip install -r requirements.txt

echo "Running migrations..."
python manage.py migrate

echo "Collecting static files..."
python manage.py collectstatic --noinput

echo "Restarting Gunicorn..."
sudo supervisorctl restart arduino-store

echo "Reloading Nginx..."
sudo nginx -s reload

echo "✓ Deployment update complete!"
