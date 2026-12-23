"""FastAPI application for Billal Store (বিল্লাল স্টোর) Baki Khata backend."""

from __future__ import annotations

import time
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Any, Optional

import aiosqlite
from fastapi import Depends, FastAPI, Header, HTTPException, Query, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse

from app.config import settings
from app.database import ensure_owner_seeded, get_db, init_db
from app.schemas import (
    BakiCreateIn,
    CategorySummaryOut,
    CustomerIn,
    CustomerLedgerOut,
    CustomerOut,
    CustomerUpdateIn,
    DashboardSummaryOut,
    LedgerActionOut,
    LedgerEntryOut,
    PaymentCreateIn,
    ProductIn,
    ProductOut,
    ProductUpdateIn,
    RequestOtpIn,
    RequestOtpOut,
    UpdateProfileIn,
    UserOut,
    VerifyOtpIn,
    VerifyOtpOut,
)
from app.security import (
    create_access_token,
    generate_otp,
    hash_otp,
    normalize_bd_phone,
    to_whatsapp_phone,
    verify_access_token,
)


@asynccontextmanager
async def lifespan(_: FastAPI):
    await init_db()
    yield


app = FastAPI(
    title="বিল্লাল স্টোর (Billal Store) API",
    version="1.0.0",
    description="দোকানের বাকির খাতা, পণ্য তালিকা ও কাস্টমার ম্যানেজমেন্ট API",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


async def get_current_user(
    authorization: Optional[str] = Header(default=None),
) -> dict[str, Any]:
    """Authenticate bearer token and return the shopkeeper record."""
    if not authorization or not authorization.lower().startswith("bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="লগইন করা নেই",
        )
    token = authorization.split(" ", 1)[1].strip()
    try:
        payload = verify_access_token(token)
        user_id = int(payload["sub"])
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="সেশন মেয়াদ শেষ হয়েছে, আবার লগইন করুন",
        ) from exc

    async with get_db() as db:
        cur = await db.execute(
            "SELECT id, phone, name, store_name FROM users WHERE id = ?",
            (user_id,),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="ব্যবহারকারী পাওয়া যায়নি",
            )
        return dict(row)


def _row_to_product(row: aiosqlite.Row) -> ProductOut:
    keys = row.keys()
    return ProductOut(
        id=row["id"],
        name=row["name"],
        category=row["category"],
        subcategory=row["subcategory"],
        price=float(row["price"]),
        unit=row["unit"],
        image_key=str(row["image_key"]) if "image_key" in keys else "",
        is_active=bool(row["is_active"]),
    )


def _row_to_ledger_entry(row: aiosqlite.Row) -> LedgerEntryOut:
    return LedgerEntryOut(
        id=row["id"],
        customer_id=row["customer_id"],
        entry_type=row["entry_type"],
        product_id=row["product_id"],
        product_name=row["product_name"],
        category=row["category"],
        subcategory=row["subcategory"],
        quantity=float(row["quantity"]),
        unit_price=float(row["unit_price"]),
        total_amount=float(row["total_amount"]),
        note=row["note"],
        created_at=row["created_at"],
    )


async def _fetch_customer_with_balance(
    db: aiosqlite.Connection, owner_id: int, customer_id: int
) -> CustomerOut:
    cur = await db.execute(
        """
        SELECT
            c.id,
            c.name,
            c.phone,
            c.address,
            c.note,
            COALESCE(SUM(CASE WHEN l.entry_type = 'baki' THEN l.total_amount ELSE 0 END), 0) AS total_baki,
            COALESCE(SUM(CASE WHEN l.entry_type = 'payment' THEN l.total_amount ELSE 0 END), 0) AS total_paid,
            MAX(l.created_at) AS last_activity
        FROM customers c
        LEFT JOIN ledger_entries l
            ON l.customer_id = c.id AND l.owner_id = c.owner_id
        WHERE c.owner_id = ? AND c.id = ?
        GROUP BY c.id
        """,
        (owner_id, customer_id),
    )
    row = await cur.fetchone()
    if not row:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="কাস্টমার পাওয়া যায়নি",
        )
    total_baki = round(float(row["total_baki"]), 2)
    total_paid = round(float(row["total_paid"]), 2)
    return CustomerOut(
        id=row["id"],
        name=row["name"],
        phone=row["phone"],
        whatsapp_phone=to_whatsapp_phone(row["phone"]),
        address=row["address"],
        note=row["note"],
        total_baki=total_baki,
        total_paid=total_paid,
        due_amount=round(max(0.0, total_baki - total_paid), 2),
        last_activity=row["last_activity"],
    )


def _build_reminder_message(store_name: str, customer: CustomerOut) -> str:
    due_str = (
        f"{int(customer.due_amount)}"
        if customer.due_amount == int(customer.due_amount)
        else f"{customer.due_amount:.2f}"
    )
    return (
        f"আসসালামু আলাইকুম {customer.name}, "
        f"{store_name}-এ আপনার মোট বাকি {due_str} টাকা। "
        "অনুগ্রহ করে সুবিধামতো বাকি টাকা পরিশোধ করার অনুরোধ রইল। ধন্যবাদ।"
    )


STATIC_DIR = Path(__file__).resolve().parent / "static"


@app.get("/", include_in_schema=False)
async def serve_web_app() -> FileResponse:
    return FileResponse(STATIC_DIR / "index.html")


@app.get("/manifest.json", include_in_schema=False)
async def serve_manifest() -> FileResponse:
    return FileResponse(
        STATIC_DIR / "manifest.json", media_type="application/manifest+json"
    )


@app.get("/sw.js", include_in_schema=False)
async def serve_sw() -> FileResponse:
    return FileResponse(
        STATIC_DIR / "sw.js", media_type="application/javascript"
    )


@app.get("/icon.svg", include_in_schema=False)
async def serve_icon() -> FileResponse:
    return FileResponse(STATIC_DIR / "icon.svg", media_type="image/svg+xml")


@app.get("/health")
async def health() -> dict[str, str]:
    return {"status": "ok", "app": settings.app_name}


@app.post("/auth/request-otp", response_model=RequestOtpOut)
async def request_otp(body: RequestOtpIn) -> RequestOtpOut:
    try:
        phone = normalize_bd_phone(body.phone)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    otp = generate_otp(4)
    expires_at = int(time.time()) + settings.otp_expiry_minutes * 60

    async with get_db() as db:
        await db.execute(
            """
            INSERT INTO otp_codes (phone, otp_hash, expires_at, attempts)
            VALUES (?, ?, ?, 0)
            ON CONFLICT(phone) DO UPDATE SET
                otp_hash = excluded.otp_hash,
                expires_at = excluded.expires_at,
                attempts = 0
            """,
            (phone, hash_otp(phone, otp), expires_at),
        )
        await db.commit()

    return RequestOtpOut(
        phone=phone,
        message=f"{phone} নম্বরে OTP পাঠানো হয়েছে",
        expires_in_seconds=settings.otp_expiry_minutes * 60,
        debug_otp=otp if settings.debug_return_otp else None,
    )


@app.post("/auth/verify-otp", response_model=VerifyOtpOut)
async def verify_otp(body: VerifyOtpIn) -> VerifyOtpOut:
    try:
        phone = normalize_bd_phone(body.phone)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    async with get_db() as db:
        cur = await db.execute(
            "SELECT otp_hash, expires_at, attempts FROM otp_codes WHERE phone = ?",
            (phone,),
        )
        otp_row = await cur.fetchone()
        if not otp_row:
            raise HTTPException(
                status_code=400, detail="প্রথমে OTP কোড পাঠান"
            )
        if int(otp_row["expires_at"]) < int(time.time()):
            raise HTTPException(
                status_code=400, detail="OTP-এর মেয়াদ শেষ, আবার চেষ্টা করুন"
            )
        if int(otp_row["attempts"]) >= 5:
            raise HTTPException(
                status_code=429,
                detail="অনেকবার ভুল OTP দেওয়া হয়েছে, নতুন OTP নিন",
            )

        if hash_otp(phone, body.otp.strip()) != otp_row["otp_hash"]:
            await db.execute(
                "UPDATE otp_codes SET attempts = attempts + 1 WHERE phone = ?",
                (phone,),
            )
            await db.commit()
            raise HTTPException(status_code=400, detail="ভুল OTP কোড")

        await db.execute("DELETE FROM otp_codes WHERE phone = ?", (phone,))

        user_cur = await db.execute(
            "SELECT id, phone, name, store_name FROM users WHERE phone = ?",
            (phone,),
        )
        user_row = await user_cur.fetchone()
        if not user_row:
            name = (body.name or "বিল্লাল").strip() or "বিল্লাল"
            store_name = (
                body.store_name or "বিল্লাল স্টোর"
            ).strip() or "বিল্লাল স্টোর"
            ins = await db.execute(
                "INSERT INTO users (phone, name, store_name) VALUES (?, ?, ?)",
                (phone, name, store_name),
            )
            await db.commit()
            user_id = int(ins.lastrowid)
            user_data = {
                "id": user_id,
                "phone": phone,
                "name": name,
                "store_name": store_name,
            }
        else:
            user_data = dict(user_row)
            user_id = int(user_data["id"])

        await ensure_owner_seeded(db, user_id)

    token = create_access_token(user_id=user_id, phone=phone)
    return VerifyOtpOut(access_token=token, user=UserOut(**user_data))


@app.get("/auth/me", response_model=UserOut)
async def get_me(user: dict[str, Any] = Depends(get_current_user)) -> UserOut:
    return UserOut(**user)


@app.patch("/auth/me", response_model=UserOut)
async def update_me(
    body: UpdateProfileIn, user: dict[str, Any] = Depends(get_current_user)
) -> UserOut:
    new_name = body.name.strip() if body.name else user["name"]
    new_store = body.store_name.strip() if body.store_name else user["store_name"]
    async with get_db() as db:
        await db.execute(
            "UPDATE users SET name = ?, store_name = ? WHERE id = ?",
            (new_name, new_store, user["id"]),
        )
        await db.commit()
    return UserOut(
        id=user["id"],
        phone=user["phone"],
        name=new_name,
        store_name=new_store,
    )


@app.get("/categories", response_model=list[CategorySummaryOut])
async def list_categories(
    user: dict[str, Any] = Depends(get_current_user),
) -> list[CategorySummaryOut]:
    async with get_db() as db:
        cur = await db.execute(
            """
            SELECT category, subcategory, COUNT(*) AS cnt
            FROM products
            WHERE owner_id = ? AND is_active = 1
            GROUP BY category, subcategory
            ORDER BY category, subcategory
            """,
            (user["id"],),
        )
        rows = await cur.fetchall()

    grouped: dict[str, dict[str, Any]] = {}
    for row in rows:
        cat = row["category"]
        if cat not in grouped:
            grouped[cat] = {"subcategories": [], "count": 0}
        grouped[cat]["subcategories"].append(row["subcategory"])
        grouped[cat]["count"] += int(row["cnt"])

    return [
        CategorySummaryOut(
            category=cat,
            subcategories=data["subcategories"],
            product_count=data["count"],
        )
        for cat, data in grouped.items()
    ]


@app.get("/products", response_model=list[ProductOut])
async def list_products(
    category: Optional[str] = Query(default=None),
    subcategory: Optional[str] = Query(default=None),
    search: Optional[str] = Query(default=None),
    include_inactive: bool = Query(default=False),
    user: dict[str, Any] = Depends(get_current_user),
) -> list[ProductOut]:
    sql = "SELECT * FROM products WHERE owner_id = ?"
    params: list[Any] = [user["id"]]

    if not include_inactive:
        sql += " AND is_active = 1"
    if category and category != "সব":
        sql += " AND category = ?"
        params.append(category)
    if subcategory and subcategory != "সব":
        sql += " AND subcategory = ?"
        params.append(subcategory)
    if search:
        sql += " AND (name LIKE ? OR category LIKE ? OR subcategory LIKE ?)"
        q = f"%{search.strip()}%"
        params.extend([q, q, q])

    sql += " ORDER BY category, subcategory, name"

    async with get_db() as db:
        cur = await db.execute(sql, params)
        rows = await cur.fetchall()
    return [_row_to_product(r) for r in rows]


@app.post("/products", response_model=ProductOut, status_code=201)
async def create_product(
    body: ProductIn, user: dict[str, Any] = Depends(get_current_user)
) -> ProductOut:
    async with get_db() as db:
        cur = await db.execute(
            """
            INSERT INTO products (owner_id, name, category, subcategory, price, unit, image_key, is_active)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                user["id"],
                body.name.strip(),
                body.category.strip(),
                body.subcategory.strip(),
                float(body.price),
                body.unit.strip(),
                body.image_key.strip(),
                1 if body.is_active else 0,
            ),
        )
        await db.commit()
        prod_cur = await db.execute(
            "SELECT * FROM products WHERE id = ?", (cur.lastrowid,)
        )
        row = await prod_cur.fetchone()
    return _row_to_product(row)


@app.patch("/products/{product_id}", response_model=ProductOut)
async def update_product(
    product_id: int,
    body: ProductUpdateIn,
    user: dict[str, Any] = Depends(get_current_user),
) -> ProductOut:
    async with get_db() as db:
        cur = await db.execute(
            "SELECT * FROM products WHERE id = ? AND owner_id = ?",
            (product_id, user["id"]),
        )
        existing = await cur.fetchone()
        if not existing:
            raise HTTPException(status_code=404, detail="পণ্য পাওয়া যায়নি")

        name = body.name.strip() if body.name is not None else existing["name"]
        category = (
            body.category.strip()
            if body.category is not None
            else existing["category"]
        )
        subcategory = (
            body.subcategory.strip()
            if body.subcategory is not None
            else existing["subcategory"]
        )
        price = (
            float(body.price)
            if body.price is not None
            else float(existing["price"])
        )
        unit = body.unit.strip() if body.unit is not None else existing["unit"]
        image_key = (
            body.image_key.strip()
            if body.image_key is not None
            else str(existing["image_key"])
        )
        is_active = (
            (1 if body.is_active else 0)
            if body.is_active is not None
            else int(existing["is_active"])
        )

        await db.execute(
            """
            UPDATE products
            SET name = ?, category = ?, subcategory = ?, price = ?, unit = ?, image_key = ?, is_active = ?
            WHERE id = ? AND owner_id = ?
            """,
            (
                name,
                category,
                subcategory,
                price,
                unit,
                image_key,
                is_active,
                product_id,
                user["id"],
            ),
        )
        await db.commit()
        updated_cur = await db.execute(
            "SELECT * FROM products WHERE id = ?", (product_id,)
        )
        row = await updated_cur.fetchone()
    return _row_to_product(row)


@app.delete("/products/{product_id}")
async def delete_product(
    product_id: int, user: dict[str, Any] = Depends(get_current_user)
) -> dict[str, str]:
    async with get_db() as db:
        cur = await db.execute(
            "DELETE FROM products WHERE id = ? AND owner_id = ?",
            (product_id, user["id"]),
        )
        await db.commit()
        if cur.rowcount == 0:
            raise HTTPException(status_code=404, detail="পণ্য পাওয়া যায়নি")
    return {"message": "পণ্য মুছে ফেলা হয়েছে"}


@app.get("/customers", response_model=list[CustomerOut])
async def list_customers(
    search: Optional[str] = Query(default=None),
    due_only: bool = Query(default=False),
    user: dict[str, Any] = Depends(get_current_user),
) -> list[CustomerOut]:
    sql = """
        SELECT
            c.id,
            c.name,
            c.phone,
            c.address,
            c.note,
            COALESCE(SUM(CASE WHEN l.entry_type = 'baki' THEN l.total_amount ELSE 0 END), 0) AS total_baki,
            COALESCE(SUM(CASE WHEN l.entry_type = 'payment' THEN l.total_amount ELSE 0 END), 0) AS total_paid,
            MAX(l.created_at) AS last_activity
        FROM customers c
        LEFT JOIN ledger_entries l
            ON l.customer_id = c.id AND l.owner_id = c.owner_id
        WHERE c.owner_id = ?
    """
    params: list[Any] = [user["id"]]
    if search:
        sql += " AND (c.name LIKE ? OR c.phone LIKE ?)"
        q = f"%{search.strip()}%"
        params.extend([q, q])

    sql += " GROUP BY c.id ORDER BY (total_baki - total_paid) DESC, c.name ASC"

    async with get_db() as db:
        cur = await db.execute(sql, params)
        rows = await cur.fetchall()

    results: list[CustomerOut] = []
    for row in rows:
        total_baki = round(float(row["total_baki"]), 2)
        total_paid = round(float(row["total_paid"]), 2)
        due_amount = round(max(0.0, total_baki - total_paid), 2)
        if due_only and due_amount <= 0:
            continue
        results.append(
            CustomerOut(
                id=row["id"],
                name=row["name"],
                phone=row["phone"],
                whatsapp_phone=to_whatsapp_phone(row["phone"]),
                address=row["address"],
                note=row["note"],
                total_baki=total_baki,
                total_paid=total_paid,
                due_amount=due_amount,
                last_activity=row["last_activity"],
            )
        )
    return results


@app.post("/customers", response_model=CustomerOut, status_code=201)
async def create_customer(
    body: CustomerIn, user: dict[str, Any] = Depends(get_current_user)
) -> CustomerOut:
    try:
        phone = normalize_bd_phone(body.phone)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    async with get_db() as db:
        try:
            cur = await db.execute(
                """
                INSERT INTO customers (owner_id, name, phone, address, note)
                VALUES (?, ?, ?, ?, ?)
                """,
                (
                    user["id"],
                    body.name.strip(),
                    phone,
                    body.address.strip(),
                    body.note.strip(),
                ),
            )
            await db.commit()
        except aiosqlite.IntegrityError as exc:
            raise HTTPException(
                status_code=409,
                detail="এই মোবাইল নম্বরের কাস্টমার আগে থেকেই আছে",
            ) from exc
        customer = await _fetch_customer_with_balance(
            db, user["id"], int(cur.lastrowid)
        )
    return customer


@app.patch("/customers/{customer_id}", response_model=CustomerOut)
async def update_customer(
    customer_id: int,
    body: CustomerUpdateIn,
    user: dict[str, Any] = Depends(get_current_user),
) -> CustomerOut:
    async with get_db() as db:
        cur = await db.execute(
            "SELECT * FROM customers WHERE id = ? AND owner_id = ?",
            (customer_id, user["id"]),
        )
        existing = await cur.fetchone()
        if not existing:
            raise HTTPException(status_code=404, detail="কাস্টমার পাওয়া যায়নি")

        phone = existing["phone"]
        if body.phone is not None:
            try:
                phone = normalize_bd_phone(body.phone)
            except ValueError as exc:
                raise HTTPException(status_code=400, detail=str(exc)) from exc

        name = body.name.strip() if body.name is not None else existing["name"]
        address = (
            body.address.strip()
            if body.address is not None
            else existing["address"]
        )
        note = body.note.strip() if body.note is not None else existing["note"]

        try:
            await db.execute(
                """
                UPDATE customers
                SET name = ?, phone = ?, address = ?, note = ?
                WHERE id = ? AND owner_id = ?
                """,
                (name, phone, address, note, customer_id, user["id"]),
            )
            await db.commit()
        except aiosqlite.IntegrityError as exc:
            raise HTTPException(
                status_code=409,
                detail="এই মোবাইল নম্বরের কাস্টমার আগে থেকেই আছে",
            ) from exc

        customer = await _fetch_customer_with_balance(
            db, user["id"], customer_id
        )
    return customer


@app.delete("/customers/{customer_id}")
async def delete_customer(
    customer_id: int, user: dict[str, Any] = Depends(get_current_user)
) -> dict[str, str]:
    async with get_db() as db:
        cur = await db.execute(
            "DELETE FROM customers WHERE id = ? AND owner_id = ?",
            (customer_id, user["id"]),
        )
        await db.commit()
        if cur.rowcount == 0:
            raise HTTPException(status_code=404, detail="কাস্টমার পাওয়া যায়নি")
    return {"message": "কাস্টমার মুছে ফেলা হয়েছে"}


@app.get("/customers/{customer_id}/ledger", response_model=CustomerLedgerOut)
async def get_customer_ledger(
    customer_id: int, user: dict[str, Any] = Depends(get_current_user)
) -> CustomerLedgerOut:
    async with get_db() as db:
        customer = await _fetch_customer_with_balance(
            db, user["id"], customer_id
        )
        cur = await db.execute(
            """
            SELECT * FROM ledger_entries
            WHERE owner_id = ? AND customer_id = ?
            ORDER BY id DESC
            """,
            (user["id"], customer_id),
        )
        rows = await cur.fetchall()
    return CustomerLedgerOut(
        customer=customer,
        entries=[_row_to_ledger_entry(r) for r in rows],
        reminder_message=_build_reminder_message(user["store_name"], customer),
    )


@app.post("/baki", response_model=LedgerActionOut, status_code=201)
async def add_baki_entry(
    body: BakiCreateIn, user: dict[str, Any] = Depends(get_current_user)
) -> LedgerActionOut:
    async with get_db() as db:
        await _fetch_customer_with_balance(db, user["id"], body.customer_id)

        product_name = (body.product_name or "").strip()
        category = body.category.strip()
        subcategory = body.subcategory.strip()
        unit_price = body.unit_price

        if body.product_id is not None:
            p_cur = await db.execute(
                "SELECT * FROM products WHERE id = ? AND owner_id = ?",
                (body.product_id, user["id"]),
            )
            prod = await p_cur.fetchone()
            if not prod:
                raise HTTPException(status_code=404, detail="পণ্য পাওয়া যায়নি")
            product_name = prod["name"]
            category = prod["category"]
            subcategory = prod["subcategory"]
            if unit_price is None:
                unit_price = float(prod["price"])

        if not product_name or unit_price is None:
            raise HTTPException(
                status_code=400,
                detail="পণ্যের নাম এবং দাম উল্লেখ করুন",
            )

        total_amount = round(float(unit_price) * float(body.quantity), 2)
        if total_amount <= 0:
            raise HTTPException(
                status_code=400, detail="মোট টাকা ০-এর বেশি হতে হবে"
            )

        cur = await db.execute(
            """
            INSERT INTO ledger_entries (
                owner_id, customer_id, entry_type, product_id,
                product_name, category, subcategory,
                quantity, unit_price, total_amount, note
            )
            VALUES (?, ?, 'baki', ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                user["id"],
                body.customer_id,
                body.product_id,
                product_name,
                category,
                subcategory,
                float(body.quantity),
                float(unit_price),
                total_amount,
                body.note.strip(),
            ),
        )
        await db.commit()

        e_cur = await db.execute(
            "SELECT * FROM ledger_entries WHERE id = ?", (cur.lastrowid,)
        )
        entry_row = await e_cur.fetchone()
        customer = await _fetch_customer_with_balance(
            db, user["id"], body.customer_id
        )

    return LedgerActionOut(
        entry=_row_to_ledger_entry(entry_row), customer=customer
    )


@app.post("/payments", response_model=LedgerActionOut, status_code=201)
async def add_payment_entry(
    body: PaymentCreateIn, user: dict[str, Any] = Depends(get_current_user)
) -> LedgerActionOut:
    async with get_db() as db:
        await _fetch_customer_with_balance(db, user["id"], body.customer_id)
        amount = round(float(body.amount), 2)
        cur = await db.execute(
            """
            INSERT INTO ledger_entries (
                owner_id, customer_id, entry_type, product_id,
                product_name, category, subcategory,
                quantity, unit_price, total_amount, note
            )
            VALUES (?, ?, 'payment', NULL, 'টাকা জমা', 'জমা', 'নগদ', 1, ?, ?, ?)
            """,
            (user["id"], body.customer_id, amount, amount, body.note.strip()),
        )
        await db.commit()
        e_cur = await db.execute(
            "SELECT * FROM ledger_entries WHERE id = ?", (cur.lastrowid,)
        )
        entry_row = await e_cur.fetchone()
        customer = await _fetch_customer_with_balance(
            db, user["id"], body.customer_id
        )

    return LedgerActionOut(
        entry=_row_to_ledger_entry(entry_row), customer=customer
    )


@app.delete("/baki/{entry_id}")
async def delete_ledger_entry(
    entry_id: int, user: dict[str, Any] = Depends(get_current_user)
) -> dict[str, Any]:
    async with get_db() as db:
        e_cur = await db.execute(
            "SELECT customer_id FROM ledger_entries WHERE id = ? AND owner_id = ?",
            (entry_id, user["id"]),
        )
        row = await e_cur.fetchone()
        if not row:
            raise HTTPException(
                status_code=404, detail="লেনদেন খুঁজে পাওয়া যায়নি"
            )
        customer_id = int(row["customer_id"])
        await db.execute(
            "DELETE FROM ledger_entries WHERE id = ? AND owner_id = ?",
            (entry_id, user["id"]),
        )
        await db.commit()
        customer = await _fetch_customer_with_balance(
            db, user["id"], customer_id
        )
    return {"message": "এন্ট্রি বাতিল করা হয়েছে", "customer": customer.model_dump()}


@app.get("/dashboard/summary", response_model=DashboardSummaryOut)
async def dashboard_summary(
    user: dict[str, Any] = Depends(get_current_user),
) -> DashboardSummaryOut:
    async with get_db() as db:
        c_cur = await db.execute(
            """
            SELECT
                c.id,
                COALESCE(SUM(CASE WHEN l.entry_type = 'baki' THEN l.total_amount ELSE 0 END), 0) AS baki,
                COALESCE(SUM(CASE WHEN l.entry_type = 'payment' THEN l.total_amount ELSE 0 END), 0) AS paid
            FROM customers c
            LEFT JOIN ledger_entries l
                ON l.customer_id = c.id AND l.owner_id = c.owner_id
            WHERE c.owner_id = ?
            GROUP BY c.id
            """,
            (user["id"],),
        )
        c_rows = await c_cur.fetchall()

        today_cur = await db.execute(
            """
            SELECT
                COALESCE(SUM(CASE WHEN entry_type = 'baki' THEN total_amount ELSE 0 END), 0) AS today_baki,
                COALESCE(SUM(CASE WHEN entry_type = 'payment' THEN total_amount ELSE 0 END), 0) AS today_paid
            FROM ledger_entries
            WHERE owner_id = ? AND date(created_at) = date('now')
            """,
            (user["id"],),
        )
        today_row = await today_cur.fetchone()

        p_cur = await db.execute(
            "SELECT COUNT(*) AS cnt FROM products WHERE owner_id = ? AND is_active = 1",
            (user["id"],),
        )
        p_row = await p_cur.fetchone()

    total_due = 0.0
    customers_with_due = 0
    for row in c_rows:
        due = max(0.0, float(row["baki"]) - float(row["paid"]))
        if due > 0:
            customers_with_due += 1
            total_due += due

    return DashboardSummaryOut(
        store_name=user["store_name"],
        total_due=round(total_due, 2),
        today_baki=round(float(today_row["today_baki"]), 2),
        today_paid=round(float(today_row["today_paid"]), 2),
        customers_with_due=customers_with_due,
        total_customers=len(c_rows),
        total_products=int(p_row["cnt"]),
    )
