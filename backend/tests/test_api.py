"""End-to-end API tests for Billal Store backend."""

from __future__ import annotations

import os
import sys
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

BACKEND_DIR = Path(__file__).resolve().parent.parent
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app import config  # noqa: E402
from app.database import init_db  # noqa: E402
from app.main import app  # noqa: E402


@pytest.fixture()
def client(tmp_path: Path):
    db_file = tmp_path / "test_billal.db"
    object.__setattr__(config.settings, "database_path", str(db_file))
    object.__setattr__(config.settings, "debug_return_otp", True)
    import asyncio

    asyncio.run(init_db(str(db_file)))
    with TestClient(app) as test_client:
        yield test_client


def _auth_headers(client: TestClient, phone: str = "+8801712345678") -> dict[str, str]:
    otp_res = client.post("/auth/request-otp", json={"phone": phone})
    assert otp_res.status_code == 200
    otp = otp_res.json()["debug_otp"]
    assert otp and len(otp) == 4

    verify_res = client.post(
        "/auth/verify-otp",
        json={"phone": phone, "otp": otp, "name": "বিল্লাল", "store_name": "বিল্লাল স্টোর"},
    )
    assert verify_res.status_code == 200
    token = verify_res.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def test_health_and_web_ui(client: TestClient):
    res = client.get("/health")
    assert res.status_code == 200
    assert res.json()["status"] == "ok"

    ui_res = client.get("/")
    assert ui_res.status_code == 200
    assert "বিল্লাল স্টোর" in ui_res.text

    assert client.get("/manifest.json").status_code == 200
    assert client.get("/sw.js").status_code == 200
    assert client.get("/icon.svg").status_code == 200


def test_otp_login_and_seeded_categories(client: TestClient):
    headers = _auth_headers(client)

    cats_res = client.get("/categories", headers=headers)
    assert cats_res.status_code == 200
    cats = {c["category"]: c["subcategories"] for c in cats_res.json()}
    assert "চা" in cats
    assert "সিগারেট" in cats
    assert "পান" in cats
    assert "বিস্কুট" in cats
    assert {"প্রিমিয়াম", "মিডিয়াম", "বাজেট", "বিড়ি"}.issubset(set(cats["সিগারেট"]))
    assert {"ক্রিম বিস্কুট", "টোস্ট ও নোনতা", "মিষ্টি বিস্কুট"}.issubset(set(cats["বিস্কুট"]))

    prods_res = client.get("/products", params={"category": "সিগারেট", "subcategory": "প্রিমিয়াম"}, headers=headers)
    assert prods_res.status_code == 200
    names = [p["name"] for p in prods_res.json()]
    assert "বেনসন এন্ড হেজেস" in names


def test_customer_baki_payment_undo_and_reminder(client: TestClient):
    headers = _auth_headers(client)

    # Create customer
    cust_res = client.post(
        "/customers",
        json={"name": "করিম মিয়া", "phone": "01811223344", "address": "বাজার রোড"},
        headers=headers,
    )
    assert cust_res.status_code == 201
    cust = cust_res.json()
    assert cust["whatsapp_phone"] == "8801811223344"
    assert cust["due_amount"] == 0.0

    # Pick Dudh Cha (15) and Goldleaf (13)
    products = client.get("/products", headers=headers).json()
    tea = next(p for p in products if p["name"] == "দুধ চা")
    cig = next(p for p in products if p["name"] == "গোল্ডলিফ")

    # Tap 1: 2x Dudh Cha = 30
    baki1 = client.post(
        "/baki",
        json={"customer_id": cust["id"], "product_id": tea["id"], "quantity": 2},
        headers=headers,
    )
    assert baki1.status_code == 201
    assert baki1.json()["customer"]["due_amount"] == 30.0

    # Tap 2: 1x Goldleaf = 13 -> total 43
    baki2 = client.post(
        "/baki",
        json={"customer_id": cust["id"], "product_id": cig["id"], "quantity": 1},
        headers=headers,
    )
    assert baki2.status_code == 201
    assert baki2.json()["customer"]["due_amount"] == 43.0

    # Record payment of 20 -> remaining 23
    pay = client.post(
        "/payments",
        json={"customer_id": cust["id"], "amount": 20, "note": "নগদ জমা"},
        headers=headers,
    )
    assert pay.status_code == 201
    assert pay.json()["customer"]["due_amount"] == 23.0

    # Check ledger + WhatsApp/SMS reminder message
    ledger = client.get(f"/customers/{cust['id']}/ledger", headers=headers).json()
    assert len(ledger["entries"]) == 3
    assert "বিল্লাল স্টোর" in ledger["reminder_message"]
    assert "23" in ledger["reminder_message"]

    # Undo baki2 (13) -> remaining 10
    undo_res = client.delete(f"/baki/{baki2.json()['entry']['id']}", headers=headers)
    assert undo_res.status_code == 200
    assert undo_res.json()["customer"]["due_amount"] == 10.0

    # Dashboard summary
    summary = client.get("/dashboard/summary", headers=headers).json()
    assert summary["total_due"] == 10.0
    assert summary["customers_with_due"] == 1
    assert summary["today_baki"] == 30.0
    assert summary["today_paid"] == 20.0
