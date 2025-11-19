"""
ASGI config for arduino_store project.
"""

import os

from django.core.asgi import get_asgi_application

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'arduino_store.settings')

application = get_asgi_application()
