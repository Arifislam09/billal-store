"""FastAPI application for Billal Store (বিল্লাল স্টোর) Baki Khata backend."""

from __future__ import annotations

import base64
import binascii
import secrets
import time
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Any, Optional

import aiosqlite
from fastapi import Depends, FastAPI, Header, HTTPException, Query, Response, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse

from app.config import settings
from app.database import ensure_owner_seeded, get_db, init_db
from app.schemas import (
    BakiCreateIn,
    BillItemIn,
    BillSubmitIn,
    BillSubmitOut,
    CategorySummaryOut,
    ChangePinIn,
    CustomerAuthOut,
    CustomerIn,
    CustomerLedgerOut,
    CustomerLoginIn,
    CustomerOut,
    CustomerPaymentIn,
    CustomerPortalOut,
    CustomerUpdateIn,
    DashboardSummaryOut,
    LedgerActionOut,
    LedgerEntryOut,
    LedgerEntryUpdateIn,
    OwnerPinLoginIn,
    PaymentCreateIn,
    ProductImageUploadIn,
    ProductImageUploadOut,
    ProductIn,
    ProductOut,
    ProductUpdateIn,
    RequestEditIn,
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
    generate_pin,
    hash_otp,
    hash_pin,
    normalize_bd_phone,
    to_whatsapp_phone,
    verify_access_token,
    verify_pin,
)


@asynccontextmanager
async def lifespan(_: FastAPI):
    await init_db()
    yield


app = FastAPI(
    title="বিল্লাল স্টোর (Billal Store) API",
    version="2.0.0",
    description="দোকানের বাকির খাতা, কাস্টমার পিন লগইন ও দুই-পক্ষের অনুমোদন API",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


def _decode_bearer(authorization: Optional[str]) -> dict[str, Any]:
    if not authorization or not authorization.lower().startswith("bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="লগইন করা নেই",
        )
    token = authorization.split(" ", 1)[1].strip()
    try:
        return verify_access_token(token)
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="সেশন মেয়াদ শেষ হয়েছে, আবার লগইন করুন",
        ) from exc


async def get_current_user(
    authorization: Optional[str] = Header(default=None),
) -> dict[str, Any]:
    """Authenticate bearer token and return the shopkeeper (owner) record."""
    payload = _decode_bearer(authorization)
    if payload.get("role", "owner") != "owner":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="শুধুমাত্র দোকানদার এই অপশন ব্যবহার করতে পারবেন",
        )
    user_id = int(payload["sub"])
    async with get_db() as db:
        cur = await db.execute(
            "SELECT id, phone, name, store_name, pin_hash FROM users WHERE id = ?",
            (user_id,),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="ব্যবহারকারী পাওয়া যায়নি",
            )
        return dict(row)


async def get_current_customer(
    authorization: Optional[str] = Header(default=None),
) -> dict[str, Any]:
    """Authenticate bearer token and return the logged-in customer record."""
    payload = _decode_bearer(authorization)
    if payload.get("role") != "customer":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="কাস্টমার অ্যাকাউন্ট দিয়ে লগইন করুন",
        )
    customer_id = int(payload["sub"])
    owner_id = int(payload["owner_id"])
    async with get_db() as db:
        cur = await db.execute(
            """
            SELECT c.*, u.store_name, u.phone AS store_phone
            FROM customers c
            JOIN users u ON u.id = c.owner_id
            WHERE c.id = ? AND c.owner_id = ?
            """,
            (customer_id, owner_id),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="কাস্টমার অ্যাকাউন্ট পাওয়া যায়নি",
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
        image_url=str(row["image_url"]) if "image_url" in keys else "",
        is_active=bool(row["is_active"]),
    )


def _row_to_ledger_entry(row: aiosqlite.Row) -> LedgerEntryOut:
    keys = row.keys()
    return LedgerEntryOut(
        id=row["id"],
        customer_id=row["customer_id"],
        customer_name=str(row["customer_name"]) if "customer_name" in keys else "",
        entry_type=row["entry_type"],
        bill_ref=str(row["bill_ref"]) if "bill_ref" in keys else "",
        status=str(row["status"]) if "status" in keys else "approved",
        created_by=str(row["created_by"]) if "created_by" in keys else "owner",
        product_id=row["product_id"],
        product_name=row["product_name"],
        category=row["category"],
        subcategory=row["subcategory"],
        quantity=float(row["quantity"]),
        unit_price=float(row["unit_price"]),
        total_amount=float(row["total_amount"]),
        note=row["note"],
        customer_note=str(row["customer_note"]) if "customer_note" in keys else "",
        created_at=row["created_at"],
    )


def _build_welcome_message(
    store_name: str, name: str, phone: str, pin_code: str
) -> str:
    return (
        f"আসসালামু আলাইকুম {name}, {store_name}-এ আপনার বাকির হিসাব অ্যাকাউন্ট খোলা হয়েছে।\n"
        f"লগইন নম্বর: {phone}\n"
        f"আপনার গোপন PIN: {pin_code}\n"
        "এই নম্বর ও PIN দিয়ে একবার লগইন করলেই আপনার প্রতিদিনের বাকি ও বিল দেখতে এবং অনুমোদন করতে পারবেন।"
    )


def _customer_from_aggregate_row(
    row: aiosqlite.Row,
    store_name: str = "বিল্লাল স্টোর",
    top_product_ids: Optional[list[int]] = None,
) -> CustomerOut:
    keys = row.keys()
    total_baki = round(float(row["total_baki"]), 2)
    total_paid = round(float(row["total_paid"]), 2)
    pending_amount = round(float(row["pending_amount"]), 2)
    pending_payment_amount = (
        round(float(row["pending_payment_amount"]), 2)
        if "pending_payment_amount" in keys
        else 0.0
    )
    pin_code = str(row["pin_code"]) if "pin_code" in keys else ""
    return CustomerOut(
        id=row["id"],
        name=row["name"],
        phone=row["phone"],
        whatsapp_phone=to_whatsapp_phone(row["phone"]),
        telegram=str(row["telegram"]) if "telegram" in keys else "",
        preferred_channel=(
            str(row["preferred_channel"]) if "preferred_channel" in keys else "whatsapp"
        ),
        pin_code=pin_code,
        address=row["address"],
        note=row["note"],
        total_baki=total_baki,
        total_paid=total_paid,
        due_amount=round(max(0.0, total_baki - total_paid), 2),
        pending_amount=pending_amount,
        pending_payment_amount=pending_payment_amount,
        pending_owner_count=int(row["pending_owner_count"]),
        pending_customer_count=int(row["pending_customer_count"]),
        last_activity=row["last_activity"],
        welcome_message=_build_welcome_message(
            store_name, row["name"], row["phone"], pin_code
        ),
        top_product_ids=top_product_ids or [],
    )


async def _fetch_top_product_ranks(
    db: aiosqlite.Connection, owner_id: int, customer_id: Optional[int] = None
) -> dict[int, list[int]]:
    sql = """
        SELECT customer_id, product_id, SUM(quantity) AS total_qty
        FROM ledger_entries
        WHERE owner_id = ? AND entry_type = 'baki' AND status != 'rejected' AND product_id IS NOT NULL
    """
    params: list[Any] = [owner_id]
    if customer_id is not None:
        sql += " AND customer_id = ?"
        params.append(customer_id)
    sql += " GROUP BY customer_id, product_id ORDER BY total_qty DESC, COUNT(*) DESC"
    cur = await db.execute(sql, params)
    rows = await cur.fetchall()
    ranks: dict[int, list[int]] = {}
    for r in rows:
        cid = int(r["customer_id"])
        ranks.setdefault(cid, []).append(int(r["product_id"]))
    return ranks


CUSTOMER_AGGREGATE_SELECT = """
    SELECT
        c.id,
        c.name,
        c.phone,
        c.telegram,
        c.preferred_channel,
        c.pin_code,
        c.address,
        c.note,
        COALESCE(SUM(CASE WHEN l.entry_type = 'baki' AND l.status != 'rejected' THEN l.total_amount ELSE 0 END), 0) AS total_baki,
        COALESCE(SUM(CASE WHEN l.entry_type = 'payment' AND l.status = 'approved' THEN l.total_amount ELSE 0 END), 0) AS total_paid,
        COALESCE(SUM(CASE WHEN l.entry_type = 'baki' AND l.status IN ('pending_customer', 'pending_owner', 'revision_requested') THEN l.total_amount ELSE 0 END), 0) AS pending_amount,
        COALESCE(SUM(CASE WHEN l.entry_type = 'payment' AND l.status IN ('pending_owner', 'revision_requested') THEN l.total_amount ELSE 0 END), 0) AS pending_payment_amount,
        COUNT(DISTINCT CASE WHEN l.status IN ('pending_owner', 'revision_requested') THEN COALESCE(NULLIF(l.bill_ref, ''), CAST(l.id AS TEXT)) END) AS pending_owner_count,
        COUNT(DISTINCT CASE WHEN l.status = 'pending_customer' THEN COALESCE(NULLIF(l.bill_ref, ''), CAST(l.id AS TEXT)) END) AS pending_customer_count,
        MAX(l.created_at) AS last_activity
    FROM customers c
    LEFT JOIN ledger_entries l
        ON l.customer_id = c.id AND l.owner_id = c.owner_id
"""


async def _fetch_customer_with_balance(
    db: aiosqlite.Connection,
    owner_id: int,
    customer_id: int,
    store_name: str = "বিল্লাল স্টোর",
) -> CustomerOut:
    cur = await db.execute(
        f"{CUSTOMER_AGGREGATE_SELECT} WHERE c.owner_id = ? AND c.id = ? GROUP BY c.id",
        (owner_id, customer_id),
    )
    row = await cur.fetchone()
    if not row:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="কাস্টমার পাওয়া যায়নি",
        )
    ranks = await _fetch_top_product_ranks(db, owner_id, customer_id)
    return _customer_from_aggregate_row(
        row, store_name=store_name, top_product_ids=ranks.get(customer_id, [])
    )


def _build_reminder_message(store_name: str, customer: CustomerOut) -> str:
    due_str = (
        f"{int(customer.due_amount)}"
        if customer.due_amount == int(customer.due_amount)
        else f"{customer.due_amount:.2f}"
    )
    pending_part = ""
    if customer.pending_amount > 0:
        p_str = (
            f"{int(customer.pending_amount)}"
            if customer.pending_amount == int(customer.pending_amount)
            else f"{customer.pending_amount:.2f}"
        )
        pending_part = f" (এবং অনুমোদনের অপেক্ষায় {p_str} টাকা)"
    return (
        f"আসসালামু আলাইকুম {customer.name}, "
        f"{store_name}-এ আপনার নিশ্চিত বাকি {due_str} টাকা{pending_part}। "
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
    return FileResponse(STATIC_DIR / "sw.js", media_type="application/javascript")


@app.get("/icon.svg", include_in_schema=False)
async def serve_icon() -> FileResponse:
    return FileResponse(STATIC_DIR / "icon.svg", media_type="image/svg+xml")


@app.get("/product-images/{filename}", include_in_schema=False)
async def serve_product_image(filename: str) -> Response:
    safe_name = Path(filename).name
    key = Path(safe_name).stem
    async with get_db() as db:
        cur = await db.execute(
            "SELECT mime_type, image_data FROM product_images WHERE image_key = ?",
            (key,),
        )
        row = await cur.fetchone()
    if row:
        return Response(
            content=bytes(row["image_data"]),
            media_type=str(row["mime_type"] or "image/jpeg"),
            headers={"Cache-Control": "public, max-age=86400"},
        )
    target = STATIC_DIR / "product_images" / safe_name
    if not target.is_file():
        raise HTTPException(status_code=404, detail="ছবি পাওয়া যায়নি")
    return FileResponse(target)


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
        u_cur = await db.execute(
            "SELECT pin_hash FROM users WHERE phone = ?", (phone,)
        )
        u_row = await u_cur.fetchone()
        has_pin = bool(u_row and u_row["pin_hash"])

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
        has_pin=has_pin,
        debug_otp=otp if settings.debug_return_otp else None,
    )


@app.post("/auth/verify-otp", response_model=VerifyOtpOut)
async def verify_otp(body: VerifyOtpIn) -> VerifyOtpOut:
    try:
        phone = normalize_bd_phone(body.phone)
        pin_hashed = hash_pin(phone, body.pin)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    async with get_db() as db:
        cur = await db.execute(
            "SELECT otp_hash, expires_at, attempts FROM otp_codes WHERE phone = ?",
            (phone,),
        )
        otp_row = await cur.fetchone()
        if not otp_row:
            raise HTTPException(status_code=400, detail="প্রথমে OTP কোড পাঠান")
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
                "INSERT INTO users (phone, name, store_name, pin_hash) VALUES (?, ?, ?, ?)",
                (phone, name, store_name, pin_hashed),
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
            await db.execute(
                "UPDATE users SET pin_hash = ? WHERE id = ?", (pin_hashed, user_id)
            )
            await db.commit()

        await ensure_owner_seeded(db, user_id)

    token = create_access_token(subject_id=user_id, phone=phone, role="owner")
    return VerifyOtpOut(
        access_token=token, role="owner", user=UserOut(**user_data, has_pin=True)
    )


@app.post("/auth/login-pin", response_model=VerifyOtpOut)
async def login_with_pin(body: OwnerPinLoginIn) -> VerifyOtpOut:
    """Authenticate shopkeeper using mobile number + secret PIN."""
    try:
        phone = normalize_bd_phone(body.phone)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    async with get_db() as db:
        cur = await db.execute(
            "SELECT id, phone, name, store_name, pin_hash FROM users WHERE phone = ?",
            (phone,),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(
                status_code=404,
                detail="এই নম্বরে দোকানদার অ্যাকাউন্ট নেই — প্রথমে নতুন পিন সেট করুন",
            )
        if not row["pin_hash"]:
            raise HTTPException(
                status_code=400,
                detail="এই অ্যাকাউন্টে PIN সেট করা নেই — OTP দিয়ে PIN সেট করুন",
            )
        if not verify_pin(phone, body.pin, row["pin_hash"]):
            raise HTTPException(
                status_code=401,
                detail="ভুল PIN! বিল্লাল-এর সঠিক PIN ছাড়া প্রবেশ করা যাবে না",
            )
        await ensure_owner_seeded(db, int(row["id"]))
        user_out = UserOut(
            id=row["id"],
            phone=row["phone"],
            name=row["name"],
            store_name=row["store_name"],
            has_pin=True,
        )

    token = create_access_token(subject_id=user_out.id, phone=phone, role="owner")
    return VerifyOtpOut(access_token=token, role="owner", user=user_out)


@app.post("/auth/change-pin")
async def change_owner_pin(
    body: ChangePinIn, user: dict[str, Any] = Depends(get_current_user)
) -> dict[str, str]:
    if user.get("pin_hash") and not verify_pin(
        user["phone"], body.current_pin, user["pin_hash"]
    ):
        raise HTTPException(status_code=401, detail="বর্তমান PIN সঠিক নয়")
    try:
        new_hash = hash_pin(user["phone"], body.new_pin)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    async with get_db() as db:
        await db.execute(
            "UPDATE users SET pin_hash = ? WHERE id = ?", (new_hash, user["id"])
        )
        await db.commit()
    return {"message": "আপনার PIN সফলভাবে পরিবর্তন হয়েছে"}


@app.post("/auth/customer-login", response_model=CustomerAuthOut)
async def customer_pin_login(body: CustomerLoginIn) -> CustomerAuthOut:
    """Authenticate a customer using their WhatsApp/Telegram mobile number and PIN."""
    try:
        phone = normalize_bd_phone(body.phone)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    async with get_db() as db:
        cur = await db.execute(
            """
            SELECT c.id, c.owner_id, c.pin_hash, u.store_name, u.phone AS store_phone
            FROM customers c
            JOIN users u ON u.id = c.owner_id
            WHERE c.phone = ?
            """,
            (phone,),
        )
        rows = await cur.fetchall()
        matched = None
        for r in rows:
            if verify_pin(phone, body.pin, r["pin_hash"]):
                matched = r
                break

        if not matched:
            raise HTTPException(
                status_code=401,
                detail="মোবাইল নম্বর বা কাস্টমার PIN সঠিক নয়",
            )

        customer = await _fetch_customer_with_balance(
            db,
            int(matched["owner_id"]),
            int(matched["id"]),
            store_name=matched["store_name"],
        )

    token = create_access_token(
        subject_id=int(matched["id"]),
        phone=phone,
        role="customer",
        owner_id=int(matched["owner_id"]),
    )
    return CustomerAuthOut(
        access_token=token,
        store_name=matched["store_name"],
        store_phone=matched["store_phone"],
        customer=customer,
    )


@app.get("/auth/me", response_model=UserOut)
async def get_me(user: dict[str, Any] = Depends(get_current_user)) -> UserOut:
    return UserOut(
        id=user["id"],
        phone=user["phone"],
        name=user["name"],
        store_name=user["store_name"],
        has_pin=bool(user.get("pin_hash")),
    )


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
        has_pin=bool(user.get("pin_hash")),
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


@app.post("/products/upload-image", response_model=ProductImageUploadOut, status_code=201)
async def upload_product_image(
    body: ProductImageUploadIn, user: dict[str, Any] = Depends(get_current_user)
) -> ProductImageUploadOut:
    """Store a shopkeeper-uploaded product image directly inside SQLite DB."""
    raw_b64 = body.data_base64.strip()
    mime = body.mime_type.strip().lower() or "image/jpeg"
    if raw_b64.startswith("data:") and ";base64," in raw_b64:
        header_part, raw_b64 = raw_b64.split(";base64,", 1)
        mime = header_part[5:].strip().lower() or mime
    if mime not in {"image/jpeg", "image/jpg", "image/png", "image/webp", "image/gif"}:
        raise HTTPException(
            status_code=400, detail="শুধুমাত্র JPG, PNG, WEBP বা GIF ছবি আপলোড করা যাবে"
        )
    if mime == "image/jpg":
        mime = "image/jpeg"
    try:
        raw_bytes = base64.b64decode(raw_b64, validate=True)
    except (binascii.Error, ValueError) as exc:
        raise HTTPException(status_code=400, detail="ছবির ডেটা সঠিক নয়") from exc
    if not raw_bytes or len(raw_bytes) > 3 * 1024 * 1024:
        raise HTTPException(
            status_code=400, detail="ছবির সাইজ ৩ মেগাবাইটের কম হতে হবে"
        )

    image_key = f"custom_{user['id']}_{int(time.time() * 1000)}_{secrets.token_hex(3)}"
    async with get_db() as db:
        await db.execute(
            """
            INSERT INTO product_images (image_key, mime_type, image_data)
            VALUES (?, ?, ?)
            """,
            (image_key, mime, raw_bytes),
        )
        await db.commit()
    return ProductImageUploadOut(
        image_key=image_key,
        url=f"/product-images/{image_key}.jpg",
    )


@app.post("/products", response_model=ProductOut, status_code=201)
async def create_product(
    body: ProductIn, user: dict[str, Any] = Depends(get_current_user)
) -> ProductOut:
    async with get_db() as db:
        cur = await db.execute(
            """
            INSERT INTO products (owner_id, name, category, subcategory, price, unit, image_key, image_url, is_active)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                user["id"],
                body.name.strip(),
                body.category.strip(),
                body.subcategory.strip(),
                float(body.price),
                body.unit.strip(),
                body.image_key.strip(),
                body.image_url.strip(),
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
        image_url = (
            body.image_url.strip()
            if body.image_url is not None
            else str(existing["image_url"])
        )
        is_active = (
            (1 if body.is_active else 0)
            if body.is_active is not None
            else int(existing["is_active"])
        )

        await db.execute(
            """
            UPDATE products
            SET name = ?, category = ?, subcategory = ?, price = ?, unit = ?, image_key = ?, image_url = ?, is_active = ?
            WHERE id = ? AND owner_id = ?
            """,
            (
                name,
                category,
                subcategory,
                price,
                unit,
                image_key,
                image_url,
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
    sql = f"{CUSTOMER_AGGREGATE_SELECT} WHERE c.owner_id = ?"
    params: list[Any] = [user["id"]]
    if search:
        sql += " AND (c.name LIKE ? OR c.phone LIKE ?)"
        q = f"%{search.strip()}%"
        params.extend([q, q])

    sql += " GROUP BY c.id ORDER BY pending_owner_count DESC, (total_baki - total_paid) DESC, c.name ASC"

    async with get_db() as db:
        cur = await db.execute(sql, params)
        rows = await cur.fetchall()
        ranks = await _fetch_top_product_ranks(db, user["id"])

    results: list[CustomerOut] = []
    for row in rows:
        cust = _customer_from_aggregate_row(
            row,
            store_name=user["store_name"],
            top_product_ids=ranks.get(int(row["id"]), []),
        )
        if due_only and cust.due_amount <= 0 and cust.pending_amount <= 0:
            continue
        results.append(cust)
    return results


@app.post("/customers", response_model=CustomerOut, status_code=201)
async def create_customer(
    body: CustomerIn, user: dict[str, Any] = Depends(get_current_user)
) -> CustomerOut:
    try:
        phone = normalize_bd_phone(body.phone)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    pin_code = generate_pin(4)
    pin_hashed = hash_pin(phone, pin_code)

    async with get_db() as db:
        try:
            cur = await db.execute(
                """
                INSERT INTO customers (
                    owner_id, name, phone, telegram, preferred_channel,
                    pin_code, pin_hash, address, note
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    user["id"],
                    body.name.strip(),
                    phone,
                    body.telegram.strip(),
                    body.preferred_channel,
                    pin_code,
                    pin_hashed,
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
            db, user["id"], int(cur.lastrowid), store_name=user["store_name"]
        )
    return customer


@app.post("/customers/{customer_id}/reset-pin", response_model=CustomerOut)
async def reset_customer_pin(
    customer_id: int, user: dict[str, Any] = Depends(get_current_user)
) -> CustomerOut:
    async with get_db() as db:
        cur = await db.execute(
            "SELECT phone FROM customers WHERE id = ? AND owner_id = ?",
            (customer_id, user["id"]),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="কাস্টমার পাওয়া যায়নি")
        pin_code = generate_pin(4)
        pin_hashed = hash_pin(row["phone"], pin_code)
        await db.execute(
            "UPDATE customers SET pin_code = ?, pin_hash = ? WHERE id = ? AND owner_id = ?",
            (pin_code, pin_hashed, customer_id, user["id"]),
        )
        await db.commit()
        return await _fetch_customer_with_balance(
            db, user["id"], customer_id, store_name=user["store_name"]
        )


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
        pin_hash = existing["pin_hash"]
        if body.phone is not None:
            try:
                phone = normalize_bd_phone(body.phone)
            except ValueError as exc:
                raise HTTPException(status_code=400, detail=str(exc)) from exc
            if existing["pin_code"]:
                pin_hash = hash_pin(phone, existing["pin_code"])

        name = body.name.strip() if body.name is not None else existing["name"]
        telegram = (
            body.telegram.strip()
            if body.telegram is not None
            else existing["telegram"]
        )
        preferred_channel = (
            body.preferred_channel
            if body.preferred_channel is not None
            else existing["preferred_channel"]
        )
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
                SET name = ?, phone = ?, telegram = ?, preferred_channel = ?,
                    pin_hash = ?, address = ?, note = ?
                WHERE id = ? AND owner_id = ?
                """,
                (
                    name,
                    phone,
                    telegram,
                    preferred_channel,
                    pin_hash,
                    address,
                    note,
                    customer_id,
                    user["id"],
                ),
            )
            await db.commit()
        except aiosqlite.IntegrityError as exc:
            raise HTTPException(
                status_code=409,
                detail="এই মোবাইল নম্বরের কাস্টমার আগে থেকেই আছে",
            ) from exc

        customer = await _fetch_customer_with_balance(
            db, user["id"], customer_id, store_name=user["store_name"]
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
            db, user["id"], customer_id, store_name=user["store_name"]
        )
        cur = await db.execute(
            """
            SELECT l.*, c.name AS customer_name
            FROM ledger_entries l
            JOIN customers c ON c.id = l.customer_id
            WHERE l.owner_id = ? AND l.customer_id = ?
            ORDER BY l.id DESC
            """,
            (user["id"], customer_id),
        )
        rows = await cur.fetchall()
    return CustomerLedgerOut(
        customer=customer,
        entries=[_row_to_ledger_entry(r) for r in rows],
        reminder_message=_build_reminder_message(user["store_name"], customer),
    )


async def _insert_bill_items(
    db: aiosqlite.Connection,
    owner_id: int,
    customer_id: int,
    items: list[BillItemIn],
    note: str,
    created_by: str,
    entry_status: str,
) -> tuple[str, list[LedgerEntryOut], float]:
    bill_ref = f"B{int(time.time())}{secrets.token_hex(2).upper()}"
    inserted_ids: list[int] = []
    grand_total = 0.0

    for item in items:
        product_name = (item.product_name or "").strip()
        category = item.category.strip()
        subcategory = item.subcategory.strip()
        unit_price = item.unit_price

        if item.product_id is not None:
            p_cur = await db.execute(
                "SELECT * FROM products WHERE id = ? AND owner_id = ?",
                (item.product_id, owner_id),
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
                status_code=400, detail="পণ্যের নাম এবং দাম উল্লেখ করুন"
            )

        total_amount = round(float(unit_price) * float(item.quantity), 2)
        if total_amount <= 0:
            raise HTTPException(
                status_code=400, detail="মোট টাকা ০-এর বেশি হতে হবে"
            )

        grand_total += total_amount
        cur = await db.execute(
            """
            INSERT INTO ledger_entries (
                owner_id, customer_id, entry_type, bill_ref, status, created_by,
                product_id, product_name, category, subcategory,
                quantity, unit_price, total_amount, note
            )
            VALUES (?, ?, 'baki', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                owner_id,
                customer_id,
                bill_ref,
                entry_status,
                created_by,
                item.product_id,
                product_name,
                category,
                subcategory,
                float(item.quantity),
                float(unit_price),
                total_amount,
                note.strip(),
            ),
        )
        inserted_ids.append(int(cur.lastrowid))

    await db.commit()
    placeholders = ",".join("?" for _ in inserted_ids)
    e_cur = await db.execute(
        f"""
        SELECT l.*, c.name AS customer_name
        FROM ledger_entries l
        JOIN customers c ON c.id = l.customer_id
        WHERE l.id IN ({placeholders})
        ORDER BY l.id DESC
        """,
        inserted_ids,
    )
    rows = await e_cur.fetchall()
    return (
        bill_ref,
        [_row_to_ledger_entry(r) for r in rows],
        round(grand_total, 2),
    )


@app.post("/bills", response_model=BillSubmitOut, status_code=201)
async def submit_owner_bill(
    body: BillSubmitIn, user: dict[str, Any] = Depends(get_current_user)
) -> BillSubmitOut:
    """Owner submits one or more items as a timestamped bill (pending customer OK)."""
    if body.customer_id is None:
        raise HTTPException(status_code=400, detail="কাস্টমার বাছাই করুন")
    async with get_db() as db:
        await _fetch_customer_with_balance(
            db, user["id"], body.customer_id, store_name=user["store_name"]
        )
        bill_ref, entries, grand_total = await _insert_bill_items(
            db=db,
            owner_id=user["id"],
            customer_id=body.customer_id,
            items=body.items,
            note=body.note,
            created_by="owner",
            entry_status="pending_customer",
        )
        customer = await _fetch_customer_with_balance(
            db, user["id"], body.customer_id, store_name=user["store_name"]
        )
    return BillSubmitOut(
        bill_ref=bill_ref,
        entries=entries,
        customer=customer,
        total_amount=grand_total,
        status="pending_customer",
    )


@app.post("/baki", response_model=LedgerActionOut, status_code=201)
async def add_baki_entry(
    body: BakiCreateIn, user: dict[str, Any] = Depends(get_current_user)
) -> LedgerActionOut:
    """Single-item owner Baki entry (created as pending customer confirmation)."""
    async with get_db() as db:
        await _fetch_customer_with_balance(
            db, user["id"], body.customer_id, store_name=user["store_name"]
        )
        _, entries, _ = await _insert_bill_items(
            db=db,
            owner_id=user["id"],
            customer_id=body.customer_id,
            items=[
                BillItemIn(
                    product_id=body.product_id,
                    product_name=body.product_name,
                    category=body.category,
                    subcategory=body.subcategory,
                    unit_price=body.unit_price,
                    quantity=body.quantity,
                )
            ],
            note=body.note,
            created_by="owner",
            entry_status="pending_customer",
        )
        customer = await _fetch_customer_with_balance(
            db, user["id"], body.customer_id, store_name=user["store_name"]
        )
    return LedgerActionOut(entry=entries[0], customer=customer)


@app.post("/payments", response_model=LedgerActionOut, status_code=201)
async def add_payment_entry(
    body: PaymentCreateIn, user: dict[str, Any] = Depends(get_current_user)
) -> LedgerActionOut:
    async with get_db() as db:
        await _fetch_customer_with_balance(
            db, user["id"], body.customer_id, store_name=user["store_name"]
        )
        amount = round(float(body.amount), 2)
        cur = await db.execute(
            """
            INSERT INTO ledger_entries (
                owner_id, customer_id, entry_type, bill_ref, status, created_by,
                product_id, product_name, category, subcategory,
                quantity, unit_price, total_amount, note
            )
            VALUES (?, ?, 'payment', '', 'approved', 'owner', NULL, 'টাকা জমা', 'জমা', 'নগদ', 1, ?, ?, ?)
            """,
            (user["id"], body.customer_id, amount, amount, body.note.strip()),
        )
        await db.commit()
        e_cur = await db.execute(
            """
            SELECT l.*, c.name AS customer_name
            FROM ledger_entries l
            JOIN customers c ON c.id = l.customer_id
            WHERE l.id = ?
            """,
            (cur.lastrowid,),
        )
        entry_row = await e_cur.fetchone()
        customer = await _fetch_customer_with_balance(
            db, user["id"], body.customer_id, store_name=user["store_name"]
        )
    return LedgerActionOut(
        entry=_row_to_ledger_entry(entry_row), customer=customer
    )


@app.get("/pending-approvals", response_model=list[LedgerEntryOut])
async def list_pending_owner_approvals(
    user: dict[str, Any] = Depends(get_current_user),
) -> list[LedgerEntryOut]:
    """List customer-submitted bills and customer edit requests waiting for Billal."""
    async with get_db() as db:
        cur = await db.execute(
            """
            SELECT l.*, c.name AS customer_name
            FROM ledger_entries l
            JOIN customers c ON c.id = l.customer_id
            WHERE l.owner_id = ? AND l.status IN ('pending_owner', 'revision_requested')
            ORDER BY l.id DESC
            """,
            (user["id"],),
        )
        rows = await cur.fetchall()
    return [_row_to_ledger_entry(r) for r in rows]


@app.patch("/ledger/{entry_id}", response_model=LedgerActionOut)
async def owner_edit_entry(
    entry_id: int,
    body: LedgerEntryUpdateIn,
    user: dict[str, Any] = Depends(get_current_user),
) -> LedgerActionOut:
    """Owner edits an entry (e.g. after customer requested revision) and sends back for OK."""
    async with get_db() as db:
        cur = await db.execute(
            "SELECT * FROM ledger_entries WHERE id = ? AND owner_id = ?",
            (entry_id, user["id"]),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="লেনদেন পাওয়া যায়নি")
        product_name = (
            body.product_name.strip()
            if body.product_name is not None
            else row["product_name"]
        )
        quantity = (
            float(body.quantity)
            if body.quantity is not None
            else float(row["quantity"])
        )
        unit_price = (
            float(body.unit_price)
            if body.unit_price is not None
            else float(row["unit_price"])
        )
        total_amount = round(quantity * unit_price, 2)
        if total_amount <= 0:
            raise HTTPException(
                status_code=400, detail="মোট টাকা ০-এর বেশি হতে হবে"
            )
        note = body.note.strip() if body.note is not None else row["note"]
        new_status = body.status if body.status is not None else "pending_customer"

        await db.execute(
            """
            UPDATE ledger_entries
            SET product_name = ?, quantity = ?, unit_price = ?, total_amount = ?,
                note = ?, customer_note = '', status = ?
            WHERE id = ? AND owner_id = ?
            """,
            (
                product_name,
                quantity,
                unit_price,
                total_amount,
                note,
                new_status,
                entry_id,
                user["id"],
            ),
        )
        if row["bill_ref"]:
            await db.execute(
                """
                UPDATE ledger_entries
                SET status = ?, customer_note = ''
                WHERE bill_ref = ? AND owner_id = ? AND status != 'rejected' AND id != ?
                """,
                (new_status, row["bill_ref"], user["id"], entry_id),
            )
        await db.commit()
        updated = await db.execute(
            """
            SELECT l.*, c.name AS customer_name
            FROM ledger_entries l
            JOIN customers c ON c.id = l.customer_id
            WHERE l.id = ?
            """,
            (entry_id,),
        )
        entry_row = await updated.fetchone()
        customer = await _fetch_customer_with_balance(
            db, user["id"], int(row["customer_id"]), store_name=user["store_name"]
        )
    return LedgerActionOut(
        entry=_row_to_ledger_entry(entry_row), customer=customer
    )


@app.post("/bills/{bill_ref}/approve")
async def owner_approve_bill(
    bill_ref: str, user: dict[str, Any] = Depends(get_current_user)
) -> dict[str, Any]:
    """Owner approves all entries in a grouped bill."""
    async with get_db() as db:
        cur = await db.execute(
            "SELECT DISTINCT customer_id FROM ledger_entries WHERE bill_ref = ? AND owner_id = ?",
            (bill_ref, user["id"]),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="বিল পাওয়া যায়নি")
        await db.execute(
            "UPDATE ledger_entries SET status = 'approved', customer_note = '' WHERE bill_ref = ? AND owner_id = ? AND status != 'rejected'",
            (bill_ref, user["id"]),
        )
        await db.commit()
        customer = await _fetch_customer_with_balance(
            db, user["id"], int(row["customer_id"]), store_name=user["store_name"]
        )
    return {"message": "সম্পূর্ণ বিল অনুমোদন করা হয়েছে", "customer": customer.model_dump()}


@app.post("/bills/{bill_ref}/reject")
async def owner_reject_bill(
    bill_ref: str, user: dict[str, Any] = Depends(get_current_user)
) -> dict[str, Any]:
    """Only the shopkeeper (owner) can cancel a bill."""
    async with get_db() as db:
        cur = await db.execute(
            "SELECT DISTINCT customer_id FROM ledger_entries WHERE bill_ref = ? AND owner_id = ?",
            (bill_ref, user["id"]),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="বিল পাওয়া যায়নি")
        await db.execute(
            "UPDATE ledger_entries SET status = 'rejected' WHERE bill_ref = ? AND owner_id = ?",
            (bill_ref, user["id"]),
        )
        await db.commit()
        customer = await _fetch_customer_with_balance(
            db, user["id"], int(row["customer_id"]), store_name=user["store_name"]
        )
    return {"message": "বিল বাতিল করা হয়েছে", "customer": customer.model_dump()}


@app.post("/ledger/{entry_id}/approve", response_model=LedgerActionOut)
async def owner_approve_entry(
    entry_id: int, user: dict[str, Any] = Depends(get_current_user)
) -> LedgerActionOut:
    """Owner approves a customer-submitted entry (or marks an entry approved)."""
    async with get_db() as db:
        cur = await db.execute(
            "SELECT * FROM ledger_entries WHERE id = ? AND owner_id = ?",
            (entry_id, user["id"]),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="লেনদেন পাওয়া যায়নি")
        await db.execute(
            "UPDATE ledger_entries SET status = 'approved' WHERE id = ? AND owner_id = ?",
            (entry_id, user["id"]),
        )
        await db.commit()
        updated = await db.execute(
            """
            SELECT l.*, c.name AS customer_name
            FROM ledger_entries l
            JOIN customers c ON c.id = l.customer_id
            WHERE l.id = ?
            """,
            (entry_id,),
        )
        entry_row = await updated.fetchone()
        customer = await _fetch_customer_with_balance(
            db, user["id"], int(row["customer_id"]), store_name=user["store_name"]
        )
    return LedgerActionOut(
        entry=_row_to_ledger_entry(entry_row), customer=customer
    )


@app.post("/ledger/{entry_id}/reject", response_model=LedgerActionOut)
async def owner_reject_entry(
    entry_id: int, user: dict[str, Any] = Depends(get_current_user)
) -> LedgerActionOut:
    async with get_db() as db:
        cur = await db.execute(
            "SELECT * FROM ledger_entries WHERE id = ? AND owner_id = ?",
            (entry_id, user["id"]),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="লেনদেন পাওয়া যায়নি")
        await db.execute(
            "UPDATE ledger_entries SET status = 'rejected' WHERE id = ? AND owner_id = ?",
            (entry_id, user["id"]),
        )
        await db.commit()
        updated = await db.execute(
            """
            SELECT l.*, c.name AS customer_name
            FROM ledger_entries l
            JOIN customers c ON c.id = l.customer_id
            WHERE l.id = ?
            """,
            (entry_id,),
        )
        entry_row = await updated.fetchone()
        customer = await _fetch_customer_with_balance(
            db, user["id"], int(row["customer_id"]), store_name=user["store_name"]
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
            raise HTTPException(status_code=404, detail="লেনদেন খুঁজে পাওয়া যায়নি")
        customer_id = int(row["customer_id"])
        await db.execute(
            "DELETE FROM ledger_entries WHERE id = ? AND owner_id = ?",
            (entry_id, user["id"]),
        )
        await db.commit()
        customer = await _fetch_customer_with_balance(
            db, user["id"], customer_id, store_name=user["store_name"]
        )
    return {"message": "এন্ট্রি বাতিল করা হয়েছে", "customer": customer.model_dump()}


@app.get("/dashboard/summary", response_model=DashboardSummaryOut)
async def dashboard_summary(
    user: dict[str, Any] = Depends(get_current_user),
) -> DashboardSummaryOut:
    async with get_db() as db:
        c_cur = await db.execute(
            f"{CUSTOMER_AGGREGATE_SELECT} WHERE c.owner_id = ? GROUP BY c.id",
            (user["id"],),
        )
        c_rows = await c_cur.fetchall()

        today_cur = await db.execute(
            """
            SELECT
                COALESCE(SUM(CASE WHEN entry_type = 'baki' AND status != 'rejected' THEN total_amount ELSE 0 END), 0) AS today_baki,
                COALESCE(SUM(CASE WHEN entry_type = 'payment' AND status = 'approved' THEN total_amount ELSE 0 END), 0) AS today_paid,
                COALESCE(SUM(CASE WHEN status = 'pending_owner' THEN 1 ELSE 0 END), 0) AS pending_approvals
            FROM ledger_entries
            WHERE owner_id = ? AND date(created_at) = date('now')
            """,
            (user["id"],),
        )
        today_row = await today_cur.fetchone()

        pend_cur = await db.execute(
            "SELECT COUNT(DISTINCT COALESCE(NULLIF(bill_ref, ''), CAST(id AS TEXT))) AS cnt FROM ledger_entries WHERE owner_id = ? AND status IN ('pending_owner', 'revision_requested')",
            (user["id"],),
        )
        pend_row = await pend_cur.fetchone()

        p_cur = await db.execute(
            "SELECT COUNT(*) AS cnt FROM products WHERE owner_id = ? AND is_active = 1",
            (user["id"],),
        )
        p_row = await p_cur.fetchone()

    total_due = 0.0
    pending_total = 0.0
    customers_with_due = 0
    for row in c_rows:
        due = max(0.0, float(row["total_baki"]) - float(row["total_paid"]))
        pend = float(row["pending_amount"])
        if due > 0:
            customers_with_due += 1
            total_due += due
        pending_total += pend

    return DashboardSummaryOut(
        store_name=user["store_name"],
        total_due=round(total_due, 2),
        pending_total=round(pending_total, 2),
        pending_approvals_count=int(pend_row["cnt"]),
        today_baki=round(float(today_row["today_baki"]), 2),
        today_paid=round(float(today_row["today_paid"]), 2),
        customers_with_due=customers_with_due,
        total_customers=len(c_rows),
        total_products=int(p_row["cnt"]),
    )


# ----------------- CUSTOMER PORTAL ENDPOINTS -----------------


@app.get("/customer-portal/me", response_model=CustomerPortalOut)
async def customer_portal_me(
    cust: dict[str, Any] = Depends(get_current_customer),
) -> CustomerPortalOut:
    async with get_db() as db:
        customer = await _fetch_customer_with_balance(
            db, int(cust["owner_id"]), int(cust["id"]), store_name=cust["store_name"]
        )
        cur = await db.execute(
            """
            SELECT l.*, c.name AS customer_name
            FROM ledger_entries l
            JOIN customers c ON c.id = l.customer_id
            WHERE l.owner_id = ? AND l.customer_id = ?
            ORDER BY l.id DESC
            """,
            (cust["owner_id"], cust["id"]),
        )
        rows = await cur.fetchall()
    return CustomerPortalOut(
        customer=customer,
        store_name=cust["store_name"],
        store_phone=cust["store_phone"],
        entries=[_row_to_ledger_entry(r) for r in rows],
    )


@app.get("/customer-portal/products", response_model=list[ProductOut])
async def customer_portal_products(
    cust: dict[str, Any] = Depends(get_current_customer),
) -> list[ProductOut]:
    async with get_db() as db:
        cur = await db.execute(
            "SELECT * FROM products WHERE owner_id = ? AND is_active = 1 ORDER BY category, subcategory, name",
            (cust["owner_id"],),
        )
        rows = await cur.fetchall()
    return [_row_to_product(r) for r in rows]


@app.post("/customer-portal/bills", response_model=BillSubmitOut, status_code=201)
async def customer_portal_submit_bill(
    body: BillSubmitIn, cust: dict[str, Any] = Depends(get_current_customer)
) -> BillSubmitOut:
    """Customer calculates and submits their own bill; waits for Billal's approval."""
    async with get_db() as db:
        bill_ref, entries, grand_total = await _insert_bill_items(
            db=db,
            owner_id=int(cust["owner_id"]),
            customer_id=int(cust["id"]),
            items=body.items,
            note=body.note,
            created_by="customer",
            entry_status="pending_owner",
        )
        customer = await _fetch_customer_with_balance(
            db, int(cust["owner_id"]), int(cust["id"]), store_name=cust["store_name"]
        )
    return BillSubmitOut(
        bill_ref=bill_ref,
        entries=entries,
        customer=customer,
        total_amount=grand_total,
        status="pending_owner",
    )


@app.post("/customer-portal/payments", response_model=LedgerActionOut, status_code=201)
async def customer_portal_submit_payment(
    body: CustomerPaymentIn, cust: dict[str, Any] = Depends(get_current_customer)
) -> LedgerActionOut:
    """Customer submits a bill payment; stays pending until shopkeeper approves."""
    method = body.method.strip() or "নগদ"
    amount = round(float(body.amount), 2)
    note = body.note.strip() or f"{method} মাধ্যমে বিল জমা দেওয়া হয়েছে"
    product_label = f"টাকা জমা ({method})"
    async with get_db() as db:
        cur = await db.execute(
            """
            INSERT INTO ledger_entries (
                owner_id, customer_id, entry_type, bill_ref, status, created_by,
                product_id, product_name, category, subcategory,
                quantity, unit_price, total_amount, note
            )
            VALUES (?, ?, 'payment', '', 'pending_owner', 'customer', NULL, ?, 'জমা', ?, 1, ?, ?, ?)
            """,
            (
                int(cust["owner_id"]),
                int(cust["id"]),
                product_label,
                method,
                amount,
                amount,
                note,
            ),
        )
        await db.commit()
        e_cur = await db.execute(
            """
            SELECT l.*, c.name AS customer_name
            FROM ledger_entries l
            JOIN customers c ON c.id = l.customer_id
            WHERE l.id = ?
            """,
            (cur.lastrowid,),
        )
        entry_row = await e_cur.fetchone()
        customer = await _fetch_customer_with_balance(
            db, int(cust["owner_id"]), int(cust["id"]), store_name=cust["store_name"]
        )
    return LedgerActionOut(
        entry=_row_to_ledger_entry(entry_row), customer=customer
    )


@app.post("/customer-portal/ledger/{entry_id}/confirm", response_model=LedgerActionOut)
async def customer_confirm_entry(
    entry_id: int, cust: dict[str, Any] = Depends(get_current_customer)
) -> LedgerActionOut:
    """Customer confirms (OK) a pending entry submitted by Billal."""
    async with get_db() as db:
        cur = await db.execute(
            "SELECT * FROM ledger_entries WHERE id = ? AND customer_id = ? AND owner_id = ?",
            (entry_id, cust["id"], cust["owner_id"]),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="বিল পাওয়া যায়নি")
        if row["status"] != "pending_customer":
            raise HTTPException(
                status_code=400, detail="এই বিলটি ইতিমধ্যেই যাচাই করা হয়েছে"
            )
        await db.execute(
            "UPDATE ledger_entries SET status = 'approved' WHERE id = ?", (entry_id,)
        )
        await db.commit()
        updated = await db.execute(
            """
            SELECT l.*, c.name AS customer_name
            FROM ledger_entries l
            JOIN customers c ON c.id = l.customer_id
            WHERE l.id = ?
            """,
            (entry_id,),
        )
        entry_row = await updated.fetchone()
        customer = await _fetch_customer_with_balance(
            db, int(cust["owner_id"]), int(cust["id"]), store_name=cust["store_name"]
        )
    return LedgerActionOut(
        entry=_row_to_ledger_entry(entry_row), customer=customer
    )


@app.post("/customer-portal/bills/{bill_ref}/confirm")
async def customer_confirm_bill(
    bill_ref: str, cust: dict[str, Any] = Depends(get_current_customer)
) -> dict[str, Any]:
    """Customer confirms (OK) all pending entries in a grouped bill."""
    async with get_db() as db:
        cur = await db.execute(
            "SELECT id FROM ledger_entries WHERE bill_ref = ? AND customer_id = ? AND owner_id = ? AND status = 'pending_customer'",
            (bill_ref, cust["id"], cust["owner_id"]),
        )
        rows = await cur.fetchall()
        if not rows:
            raise HTTPException(
                status_code=404, detail="নিশ্চিত করার মতো পেন্ডিং বিল পাওয়া যায়নি"
            )
        await db.execute(
            "UPDATE ledger_entries SET status = 'approved', customer_note = '' WHERE bill_ref = ? AND customer_id = ? AND owner_id = ? AND status = 'pending_customer'",
            (bill_ref, cust["id"], cust["owner_id"]),
        )
        await db.commit()
        customer = await _fetch_customer_with_balance(
            db, int(cust["owner_id"]), int(cust["id"]), store_name=cust["store_name"]
        )
    return {"message": "বিল নিশ্চিত (OK) করা হয়েছে", "customer": customer.model_dump()}


@app.post("/customer-portal/bills/{bill_ref}/request-edit")
async def customer_request_bill_edit(
    bill_ref: str,
    body: RequestEditIn,
    cust: dict[str, Any] = Depends(get_current_customer),
) -> dict[str, Any]:
    """Customer cannot cancel; sends the bill back to Billal for editing while keeping total."""
    async with get_db() as db:
        cur = await db.execute(
            "SELECT id FROM ledger_entries WHERE bill_ref = ? AND customer_id = ? AND owner_id = ? AND status = 'pending_customer'",
            (bill_ref, cust["id"], cust["owner_id"]),
        )
        rows = await cur.fetchall()
        if not rows:
            raise HTTPException(
                status_code=404, detail="সংশোধনের জন্য পেন্ডিং বিল পাওয়া যায়নি"
            )
        note = body.note.strip() or "কাস্টমার হিসাবটি সংশোধন করতে বলেছেন"
        await db.execute(
            "UPDATE ledger_entries SET status = 'revision_requested', customer_note = ? WHERE bill_ref = ? AND customer_id = ? AND owner_id = ? AND status = 'pending_customer'",
            (note, bill_ref, cust["id"], cust["owner_id"]),
        )
        await db.commit()
        customer = await _fetch_customer_with_balance(
            db, int(cust["owner_id"]), int(cust["id"]), store_name=cust["store_name"]
        )
    return {
        "message": "সংশোধনের অনুরোধ দোকানদারের কাছে পাঠানো হয়েছে",
        "customer": customer.model_dump(),
    }


@app.post("/customer-portal/ledger/{entry_id}/request-edit", response_model=LedgerActionOut)
async def customer_request_entry_edit(
    entry_id: int,
    body: RequestEditIn,
    cust: dict[str, Any] = Depends(get_current_customer),
) -> LedgerActionOut:
    """Customer cannot cancel; sends single entry back to Billal for editing."""
    async with get_db() as db:
        cur = await db.execute(
            "SELECT * FROM ledger_entries WHERE id = ? AND customer_id = ? AND owner_id = ?",
            (entry_id, cust["id"], cust["owner_id"]),
        )
        row = await cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="বিল পাওয়া যায়নি")
        if row["status"] != "pending_customer":
            raise HTTPException(
                status_code=400, detail="শুধু পেন্ডিং বিলে সংশোধনের অনুরোধ করা যায়"
            )
        note = body.note.strip() or "কাস্টমার হিসাবটি সংশোধন করতে বলেছেন"
        await db.execute(
            "UPDATE ledger_entries SET status = 'revision_requested', customer_note = ? WHERE id = ?",
            (note, entry_id),
        )
        await db.commit()
        updated = await db.execute(
            """
            SELECT l.*, c.name AS customer_name
            FROM ledger_entries l
            JOIN customers c ON c.id = l.customer_id
            WHERE l.id = ?
            """,
            (entry_id,),
        )
        entry_row = await updated.fetchone()
        customer = await _fetch_customer_with_balance(
            db, int(cust["owner_id"]), int(cust["id"]), store_name=cust["store_name"]
        )
    return LedgerActionOut(
        entry=_row_to_ledger_entry(entry_row), customer=customer
    )


@app.post("/customer-portal/ledger/{entry_id}/reject")
async def customer_reject_forbidden(
    entry_id: int, cust: dict[str, Any] = Depends(get_current_customer)
) -> dict[str, str]:
    raise HTTPException(
        status_code=403,
        detail="কাস্টমার বিল বাতিল করতে পারবেন না, সংশোধনের অনুরোধ পাঠান",
    )
