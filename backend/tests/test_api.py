"""End-to-end API tests for Billal Store backend (PIN auth, batch bills, two-way approvals)."""

from __future__ import annotations

import asyncio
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
    asyncio.run(init_db(str(db_file)))
    with TestClient(app) as test_client:
        yield test_client


def _auth_headers(
    client: TestClient, phone: str = "+8801712345678", pin: str = "4321"
) -> dict[str, str]:
    otp_res = client.post("/auth/request-otp", json={"phone": phone})
    assert otp_res.status_code == 200
    otp = otp_res.json()["debug_otp"]
    assert otp and len(otp) == 4

    verify_res = client.post(
        "/auth/verify-otp",
        json={
            "phone": phone,
            "otp": otp,
            "pin": pin,
            "name": "বিল্লাল",
            "store_name": "বিল্লাল স্টোর",
        },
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


def test_owner_pin_login_and_seeded_categories(client: TestClient):
    headers = _auth_headers(client, pin="5678")

    # Wrong PIN must be rejected
    bad_login = client.post(
        "/auth/login-pin", json={"phone": "01712345678", "pin": "0000"}
    )
    assert bad_login.status_code == 401

    # Correct PIN works
    ok_login = client.post(
        "/auth/login-pin", json={"phone": "01712345678", "pin": "5678"}
    )
    assert ok_login.status_code == 200
    assert ok_login.json()["user"]["has_pin"] is True

    cats_res = client.get("/categories", headers=headers)
    assert cats_res.status_code == 200
    cats = {c["category"]: c["subcategories"] for c in cats_res.json()}
    assert "চা" in cats
    assert "সিগারেট" in cats
    assert "পান" in cats
    assert "বিস্কুট" in cats
    assert {"প্রিমিয়াম", "মিডিয়াম", "বাজেট", "বিড়ি"}.issubset(set(cats["সিগারেট"]))

    prods_res = client.get(
        "/products",
        params={"category": "সিগারেট", "subcategory": "প্রিমিয়াম"},
        headers=headers,
    )
    assert prods_res.status_code == 200
    assert any(p["image_key"] == "cig_benson" for p in prods_res.json())


def test_two_way_bill_approval_customer_pin_and_payment(client: TestClient):
    owner_headers = _auth_headers(client, pin="1122")

    # Owner creates customer -> receives auto-generated 4-digit PIN + welcome message
    cust_res = client.post(
        "/customers",
        json={
            "name": "করিম মিয়া",
            "phone": "01811223344",
            "telegram": "@karim",
            "preferred_channel": "whatsapp",
            "address": "বাজার রোড",
        },
        headers=owner_headers,
    )
    assert cust_res.status_code == 201
    cust = cust_res.json()
    assert len(cust["pin_code"]) == 4
    assert cust["pin_code"] in cust["welcome_message"]
    assert cust["whatsapp_phone"] == "8801811223344"

    # Customer logs in using phone + PIN
    cust_login = client.post(
        "/auth/customer-login",
        json={"phone": "01811223344", "pin": cust["pin_code"]},
    )
    assert cust_login.status_code == 200
    cust_headers = {"Authorization": f"Bearer {cust_login.json()['access_token']}"}

    products = client.get("/products", headers=owner_headers).json()
    tea = next(p for p in products if p["name"] == "দুধ চা")
    cig = next(p for p in products if p["name"] == "গোল্ডলিফ")

    # 1. Owner submits multi-item bill -> starts pending_customer
    bill_res = client.post(
        "/bills",
        json={
            "customer_id": cust["id"],
            "items": [
                {"product_id": tea["id"], "quantity": 2},
                {"product_id": cig["id"], "quantity": 1},
            ],
        },
        headers=owner_headers,
    )
    assert bill_res.status_code == 201
    bill = bill_res.json()
    assert bill["total_amount"] == 43.0
    assert bill["status"] == "pending_customer"
    assert bill["customer"]["pending_amount"] == 43.0
    assert bill["customer"]["due_amount"] == 0.0

    # Customer views ledger & confirms OK on each entry
    portal = client.get("/customer-portal/me", headers=cust_headers).json()
    assert len(portal["entries"]) == 2
    for e in portal["entries"]:
        conf = client.post(
            f"/customer-portal/ledger/{e['id']}/confirm", headers=cust_headers
        )
        assert conf.status_code == 200

    # 2. Customer submits their own bill -> starts pending_owner
    self_bill = client.post(
        "/customer-portal/bills",
        json={"items": [{"product_id": tea["id"], "quantity": 1}]},
        headers=cust_headers,
    )
    assert self_bill.status_code == 201
    assert self_bill.json()["status"] == "pending_owner"

    # Owner sees it in /pending-approvals and approves it
    pending = client.get("/pending-approvals", headers=owner_headers).json()
    assert len(pending) == 1
    app_res = client.post(
        f"/ledger/{pending[0]['id']}/approve", headers=owner_headers
    )
    assert app_res.status_code == 200
    assert app_res.json()["customer"]["due_amount"] == 58.0

    # Owner records payment of 20 -> remaining confirmed due 38
    pay = client.post(
        "/payments",
        json={"customer_id": cust["id"], "amount": 20, "note": "নগদ জমা"},
        headers=owner_headers,
    )
    assert pay.status_code == 201
    assert pay.json()["customer"]["due_amount"] == 38.0
