"""Application configuration for Billal Store backend."""

from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent.parent
load_dotenv(BASE_DIR / ".env")


@dataclass(frozen=True)
class Settings:
    app_name: str = os.getenv("APP_NAME", "বিল্লাল স্টোর (Billal Store)")
    database_path: str = os.getenv(
        "DATABASE_PATH", str(BASE_DIR / "billal_store.db")
    )
    secret_key: str = os.getenv(
        "SECRET_KEY", "billal-store-dev-secret-change-me"
    )
    otp_expiry_minutes: int = int(os.getenv("OTP_EXPIRY_MINUTES", "5"))
    debug_return_otp: bool = (
        os.getenv("DEBUG_RETURN_OTP", "true").lower() == "true"
    )


settings = Settings()
