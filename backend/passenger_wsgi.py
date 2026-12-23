"""WSGI entrypoint for cPanel CloudLinux Python Selector (Phusion Passenger)."""

from __future__ import annotations

import asyncio
import sys
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
if str(BASE_DIR) not in sys.path:
    sys.path.insert(0, str(BASE_DIR))

from a2wsgi import ASGIMiddleware  # noqa: E402
from app.database import init_db  # noqa: E402
from app.main import app  # noqa: E402

# Ensure SQLite tables exist at Passenger startup
asyncio.run(init_db())

# Passenger expects a WSGI callable named `application`
application = ASGIMiddleware(app)
