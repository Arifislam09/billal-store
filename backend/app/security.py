"""Phone normalization, PIN/OTP hashing, and signed bearer token helpers."""

from __future__ import annotations

import base64
import hashlib
import hmac
import json
import re
import secrets
import time
from typing import Any, Optional

from app.config import settings


def normalize_bd_phone(raw_phone: str) -> str:
    """Normalize Bangladesh mobile numbers to 11-digit local format (01XXXXXXXXX)."""
    digits = re.sub(r"\D", "", raw_phone or "")
    if digits.startswith("880") and len(digits) == 13:
        digits = "0" + digits[3:]
    elif digits.startswith("1") and len(digits) == 10:
        digits = "0" + digits
    if not re.fullmatch(r"01[3-9]\d{8}", digits):
        raise ValueError(
            "সঠিক বাংলাদেশি মোবাইল নম্বর দিন (যেমন: 017XXXXXXXX)"
        )
    return digits


def to_whatsapp_phone(local_phone: str) -> str:
    """Convert 01XXXXXXXXX to international digits 8801XXXXXXXXX for WhatsApp/Telegram."""
    digits = re.sub(r"\D", "", local_phone or "")
    if digits.startswith("01") and len(digits) == 11:
        return "88" + digits
    if digits.startswith("8801") and len(digits) == 13:
        return digits
    return digits


def generate_otp(length: int = 4) -> str:
    """Generate a numeric OTP code."""
    return "".join(str(secrets.randbelow(10)) for _ in range(length))


def generate_pin(length: int = 4) -> str:
    """Generate a numeric 4-digit PIN (1000-9999)."""
    if length == 4:
        return str(1000 + secrets.randbelow(9000))
    return "".join(str(secrets.randbelow(10)) for _ in range(length))


def hash_otp(phone: str, otp: str) -> str:
    """Hash OTP bound to the normalized phone number."""
    payload = f"{phone}:{otp}:{settings.secret_key}".encode("utf-8")
    return hashlib.sha256(payload).hexdigest()


def hash_pin(phone: str, pin: str) -> str:
    """Hash a user or customer PIN bound to their normalized phone number."""
    clean_pin = (pin or "").strip()
    if not re.fullmatch(r"\d{4,8}", clean_pin):
        raise ValueError("PIN অবশ্যই ৪ থেকে ৮ সংখ্যার হতে হবে")
    salt = f"{phone}:{settings.secret_key}".encode("utf-8")
    dk = hashlib.pbkdf2_hmac("sha256", clean_pin.encode("utf-8"), salt, 50_000)
    return dk.hex()


def verify_pin(phone: str, pin: str, pin_hash: str) -> bool:
    """Verify a PIN against a stored PBKDF2 hash."""
    if not pin_hash:
        return False
    try:
        candidate = hash_pin(phone, pin)
    except ValueError:
        return False
    return hmac.compare_digest(candidate, pin_hash)


def create_access_token(
    subject_id: int,
    phone: str,
    role: str = "owner",
    owner_id: Optional[int] = None,
    ttl_seconds: int = 60 * 60 * 24 * 365,
) -> str:
    """Create a long-lived HMAC-SHA256 signed bearer token for one-time phone login."""
    header = {"alg": "HS256", "typ": "JWT"}
    payload = {
        "sub": subject_id,
        "phone": phone,
        "role": role,
        "owner_id": owner_id if owner_id is not None else subject_id,
        "iat": int(time.time()),
        "exp": int(time.time()) + ttl_seconds,
    }
    h_b64 = _b64encode(json.dumps(header, separators=(",", ":")).encode("utf-8"))
    p_b64 = _b64encode(json.dumps(payload, separators=(",", ":")).encode("utf-8"))
    signing_input = f"{h_b64}.{p_b64}".encode("utf-8")
    sig = hmac.new(
        settings.secret_key.encode("utf-8"), signing_input, hashlib.sha256
    ).digest()
    return f"{h_b64}.{p_b64}.{_b64encode(sig)}"


def verify_access_token(token: str) -> dict[str, Any]:
    """Verify and decode an HMAC-SHA256 bearer token."""
    parts = (token or "").split(".")
    if len(parts) != 3:
        raise ValueError("Invalid token format")
    h_b64, p_b64, s_b64 = parts
    signing_input = f"{h_b64}.{p_b64}".encode("utf-8")
    expected_sig = hmac.new(
        settings.secret_key.encode("utf-8"), signing_input, hashlib.sha256
    ).digest()
    actual_sig = _b64decode(s_b64)
    if not hmac.compare_digest(expected_sig, actual_sig):
        raise ValueError("Invalid token signature")
    payload = json.loads(_b64decode(p_b64).decode("utf-8"))
    if int(payload.get("exp", 0)) < int(time.time()):
        raise ValueError("Token expired")
    return payload


def _b64encode(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def _b64decode(data: str) -> bytes:
    padding = "=" * (-len(data) % 4)
    return base64.urlsafe_b64decode(data + padding)
