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

    # Seeded product image is served directly from SQLite DB
    img_res = client.get("/product-images/cig_benson.jpg")
    assert img_res.status_code == 200
    assert len(img_res.content) > 500

    # Shopkeeper can upload a custom product photo into SQLite DB and attach to product
    import base64
    sample_png = base64.b64decode(
        "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="
    )
    up_res = client.post(
        "/products/upload-image",
        json={"data_base64": base64.b64encode(sample_png).decode("ascii"), "mime_type": "image/png"},
        headers=headers,
    )
    assert up_res.status_code == 201
    up_key = up_res.json()["image_key"]
    assert up_key.startswith("custom_")
    created_prod = client.post(
        "/products",
        json={
            "name": "নতুন চকলেট",
            "category": "বিস্কুট",
            "subcategory": "সাধারণ",
            "price": 10,
            "unit": "পিস",
            "image_key": up_key,
        },
        headers=headers,
    )
    assert created_prod.status_code == 201
    assert created_prod.json()["image_key"] == up_key
    served_custom = client.get(up_res.json()["url"])
    assert served_custom.status_code == 200
    assert served_custom.content == sample_png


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

    # 1. Owner submits multi-item bill -> starts pending_customer, ALREADY counted in due_amount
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
    bill_ref = bill["bill_ref"]
    assert bill["total_amount"] == 43.0
    assert bill["status"] == "pending_customer"
    assert bill["customer"]["pending_amount"] == 43.0
    assert bill["customer"]["due_amount"] == 43.0

    # Customer cannot reject/cancel a bill
    portal = client.get("/customer-portal/me", headers=cust_headers).json()
    assert len(portal["entries"]) == 2
    tea_entry = next(e for e in portal["entries"] if e["product_name"] == "দুধ চা")
    forbid_res = client.post(
        f"/customer-portal/ledger/{tea_entry['id']}/reject", headers=cust_headers
    )
    assert forbid_res.status_code == 403

    # Customer requests edit on the grouped bill -> still in due_amount, goes to owner's queue
    edit_req = client.post(
        f"/customer-portal/bills/{bill_ref}/request-edit",
        json={"note": "দুধ চা ১ কাপ হবে"},
        headers=cust_headers,
    )
    assert edit_req.status_code == 200
    assert edit_req.json()["customer"]["due_amount"] == 43.0

    pending = client.get("/pending-approvals", headers=owner_headers).json()
    assert len(pending) == 2
    assert pending[0]["status"] == "revision_requested"
    assert pending[0]["customer_note"] == "দুধ চা ১ কাপ হবে"

    # Owner edits tea quantity from 2 -> 1 (15 + 13 = 28)
    edited = client.patch(
        f"/ledger/{tea_entry['id']}",
        json={"quantity": 1},
        headers=owner_headers,
    )
    assert edited.status_code == 200
    assert edited.json()["customer"]["due_amount"] == 28.0

    # Customer confirms the ENTIRE grouped bill with 1 click
    conf_bill = client.post(
        f"/customer-portal/bills/{bill_ref}/confirm", headers=cust_headers
    )
    assert conf_bill.status_code == 200
    assert conf_bill.json()["customer"]["due_amount"] == 28.0
    assert conf_bill.json()["customer"]["pending_amount"] == 0.0

    # 2. Customer submits their own bill -> included in due_amount immediately as pending_owner
    self_bill = client.post(
        "/customer-portal/bills",
        json={"items": [{"product_id": tea["id"], "quantity": 1}]},
        headers=cust_headers,
    )
    assert self_bill.status_code == 201
    self_ref = self_bill.json()["bill_ref"]
    assert self_bill.json()["status"] == "pending_owner"
    assert self_bill.json()["customer"]["due_amount"] == 43.0

    # Owner approves grouped bill
    app_res = client.post(
        f"/bills/{self_ref}/approve", headers=owner_headers
    )
    assert app_res.status_code == 200
    assert app_res.json()["customer"]["due_amount"] == 43.0
    assert app_res.json()["customer"]["pending_amount"] == 0.0
    # Customer's most-bought product (tea: qty 2) appears first in top_product_ids
    assert app_res.json()["customer"]["top_product_ids"][0] == tea["id"]

    # Owner can cancel a bill (only owner) -> subtracts from due_amount
    cancel_bill = client.post(
        "/bills",
        json={"customer_id": cust["id"], "items": [{"product_id": tea["id"], "quantity": 1}]},
        headers=owner_headers,
    ).json()
    assert cancel_bill["customer"]["due_amount"] == 58.0
    rej_res = client.post(
        f"/bills/{cancel_bill['bill_ref']}/reject", headers=owner_headers
    )
    assert rej_res.status_code == 200
    assert rej_res.json()["customer"]["due_amount"] == 43.0

    # Owner records payment of 20 -> remaining due 23
    pay = client.post(
        "/payments",
        json={"customer_id": cust["id"], "amount": 20, "note": "নগদ জমা"},
        headers=owner_headers,
    )
    assert pay.status_code == 201
    assert pay.json()["customer"]["due_amount"] == 23.0

    # 3. Customer submits payment of 15 -> stays pending_owner, due remains 23 until owner approves
    cust_pay = client.post(
        "/customer-portal/payments",
        json={"amount": 15, "method": "বিকাশ", "note": "Trx123"},
        headers=cust_headers,
    )
    assert cust_pay.status_code == 201
    cust_pay_data = cust_pay.json()
    assert cust_pay_data["entry"]["entry_type"] == "payment"
    assert cust_pay_data["entry"]["status"] == "pending_owner"
    assert cust_pay_data["customer"]["due_amount"] == 23.0
    assert cust_pay_data["customer"]["total_paid"] == 20.0
    assert cust_pay_data["customer"]["pending_payment_amount"] == 15.0

    # Payment appears in owner's pending approvals
    owner_pending = client.get("/pending-approvals", headers=owner_headers).json()
    pay_id = cust_pay_data["entry"]["id"]
    assert any(p["id"] == pay_id and p["entry_type"] == "payment" for p in owner_pending)

    # Owner approves payment -> now deducted from due_amount (23 - 15 = 8)
    pay_app = client.post(f"/ledger/{pay_id}/approve", headers=owner_headers)
    assert pay_app.status_code == 200
    assert pay_app.json()["entry"]["status"] == "approved"
    assert pay_app.json()["customer"]["due_amount"] == 8.0
    assert pay_app.json()["customer"]["total_paid"] == 35.0
    assert pay_app.json()["customer"]["pending_payment_amount"] == 0.0

    # Rejected customer payment does NOT reduce due_amount
    bad_pay = client.post(
        "/customer-portal/payments",
        json={"amount": 8, "method": "নগদ", "note": "ভুল দাবি"},
        headers=cust_headers,
    )
    assert bad_pay.status_code == 201
    bad_id = bad_pay.json()["entry"]["id"]
    rej_pay = client.post(f"/ledger/{bad_id}/reject", headers=owner_headers)
    assert rej_pay.status_code == 200
    assert rej_pay.json()["entry"]["status"] == "rejected"
    assert rej_pay.json()["customer"]["due_amount"] == 8.0
    assert rej_pay.json()["customer"]["pending_payment_amount"] == 0.0
