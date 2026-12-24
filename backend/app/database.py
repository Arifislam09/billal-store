"""SQLite database initialization, migrations, and default store seeding."""

from __future__ import annotations

from contextlib import asynccontextmanager
from pathlib import Path
from typing import AsyncIterator

import aiosqlite

from app.config import settings
from app.seed_data import DEFAULT_PRODUCTS, IMAGE_KEY_BY_NAME

SCHEMA_SQL = """
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    phone TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL DEFAULT 'বিল্লাল',
    store_name TEXT NOT NULL DEFAULT 'বিল্লাল স্টোর',
    pin_hash TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS otp_codes (
    phone TEXT PRIMARY KEY,
    otp_hash TEXT NOT NULL,
    expires_at INTEGER NOT NULL,
    attempts INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS products (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    owner_id INTEGER NOT NULL,
    name TEXT NOT NULL,
    category TEXT NOT NULL,
    subcategory TEXT NOT NULL DEFAULT 'সাধারণ',
    price REAL NOT NULL CHECK (price >= 0),
    unit TEXT NOT NULL DEFAULT 'পিস',
    image_key TEXT NOT NULL DEFAULT '',
    image_url TEXT NOT NULL DEFAULT '',
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS product_images (
    image_key TEXT PRIMARY KEY,
    mime_type TEXT NOT NULL DEFAULT 'image/jpeg',
    image_data BLOB NOT NULL,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_products_owner_cat
    ON products(owner_id, category, subcategory);

CREATE TABLE IF NOT EXISTS customers (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    owner_id INTEGER NOT NULL,
    name TEXT NOT NULL,
    phone TEXT NOT NULL,
    telegram TEXT NOT NULL DEFAULT '',
    preferred_channel TEXT NOT NULL DEFAULT 'whatsapp',
    pin_code TEXT NOT NULL DEFAULT '',
    pin_hash TEXT NOT NULL DEFAULT '',
    address TEXT NOT NULL DEFAULT '',
    note TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    UNIQUE(owner_id, phone),
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_customers_owner
    ON customers(owner_id, name);

CREATE TABLE IF NOT EXISTS ledger_entries (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    owner_id INTEGER NOT NULL,
    customer_id INTEGER NOT NULL,
    entry_type TEXT NOT NULL CHECK (entry_type IN ('baki', 'payment')),
    bill_ref TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'approved' CHECK (status IN ('pending_customer', 'pending_owner', 'revision_requested', 'approved', 'rejected')),
    created_by TEXT NOT NULL DEFAULT 'owner' CHECK (created_by IN ('owner', 'customer')),
    product_id INTEGER,
    product_name TEXT NOT NULL DEFAULT '',
    category TEXT NOT NULL DEFAULT '',
    subcategory TEXT NOT NULL DEFAULT '',
    quantity REAL NOT NULL DEFAULT 1 CHECK (quantity > 0),
    unit_price REAL NOT NULL DEFAULT 0 CHECK (unit_price >= 0),
    total_amount REAL NOT NULL CHECK (total_amount > 0),
    note TEXT NOT NULL DEFAULT '',
    customer_note TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_ledger_customer
    ON ledger_entries(owner_id, customer_id, created_at DESC);
"""

_initialized_paths: set[str] = set()


async def _add_column_if_missing(
    db: aiosqlite.Connection, table: str, column: str, definition: str
) -> None:
    cur = await db.execute(f"PRAGMA table_info({table})")
    cols = {row[1] for row in await cur.fetchall()}
    if column not in cols:
        await db.execute(f"ALTER TABLE {table} ADD COLUMN {column} {definition}")


async def _ensure_migrations(db: aiosqlite.Connection) -> None:
    """Apply safe schema migrations and backfill defaults on existing databases."""
    await _add_column_if_missing(db, "users", "pin_hash", "TEXT NOT NULL DEFAULT ''")
    await _add_column_if_missing(db, "products", "image_key", "TEXT NOT NULL DEFAULT ''")
    await _add_column_if_missing(db, "products", "image_url", "TEXT NOT NULL DEFAULT ''")
    await _add_column_if_missing(db, "customers", "telegram", "TEXT NOT NULL DEFAULT ''")
    await _add_column_if_missing(
        db, "customers", "preferred_channel", "TEXT NOT NULL DEFAULT 'whatsapp'"
    )
    await _add_column_if_missing(db, "customers", "pin_code", "TEXT NOT NULL DEFAULT ''")
    await _add_column_if_missing(db, "customers", "pin_hash", "TEXT NOT NULL DEFAULT ''")
    await _add_column_if_missing(db, "ledger_entries", "bill_ref", "TEXT NOT NULL DEFAULT ''")
    await _add_column_if_missing(
        db, "ledger_entries", "status", "TEXT NOT NULL DEFAULT 'approved'"
    )
    await _add_column_if_missing(
        db, "ledger_entries", "created_by", "TEXT NOT NULL DEFAULT 'owner'"
    )
    await _add_column_if_missing(
        db, "ledger_entries", "customer_note", "TEXT NOT NULL DEFAULT ''"
    )

    # Upgrade ledger_entries CHECK constraint if created before 'revision_requested'
    ddl_cur = await db.execute(
        "SELECT sql FROM sqlite_master WHERE type='table' AND name='ledger_entries'"
    )
    ddl_row = await ddl_cur.fetchone()
    if ddl_row and ddl_row[0] and "revision_requested" not in ddl_row[0]:
        await db.execute("PRAGMA foreign_keys = OFF;")
        await db.executescript(
            """
            CREATE TABLE ledger_entries_new (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                owner_id INTEGER NOT NULL,
                customer_id INTEGER NOT NULL,
                entry_type TEXT NOT NULL CHECK (entry_type IN ('baki', 'payment')),
                bill_ref TEXT NOT NULL DEFAULT '',
                status TEXT NOT NULL DEFAULT 'approved' CHECK (status IN ('pending_customer', 'pending_owner', 'revision_requested', 'approved', 'rejected')),
                created_by TEXT NOT NULL DEFAULT 'owner' CHECK (created_by IN ('owner', 'customer')),
                product_id INTEGER,
                product_name TEXT NOT NULL DEFAULT '',
                category TEXT NOT NULL DEFAULT '',
                subcategory TEXT NOT NULL DEFAULT '',
                quantity REAL NOT NULL DEFAULT 1 CHECK (quantity > 0),
                unit_price REAL NOT NULL DEFAULT 0 CHECK (unit_price >= 0),
                total_amount REAL NOT NULL CHECK (total_amount > 0),
                note TEXT NOT NULL DEFAULT '',
                customer_note TEXT NOT NULL DEFAULT '',
                created_at TEXT NOT NULL DEFAULT (datetime('now')),
                FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE,
                FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE,
                FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL
            );
            INSERT INTO ledger_entries_new (
                id, owner_id, customer_id, entry_type, bill_ref, status, created_by,
                product_id, product_name, category, subcategory, quantity, unit_price,
                total_amount, note, customer_note, created_at
            )
            SELECT
                id, owner_id, customer_id, entry_type, bill_ref, status, created_by,
                product_id, product_name, category, subcategory, quantity, unit_price,
                total_amount, note, customer_note, created_at
            FROM ledger_entries;
            DROP TABLE ledger_entries;
            ALTER TABLE ledger_entries_new RENAME TO ledger_entries;
            CREATE INDEX IF NOT EXISTS idx_ledger_customer
                ON ledger_entries(owner_id, customer_id, created_at DESC);
            """
        )
        await db.execute("PRAGMA foreign_keys = ON;")

    for name, img_key in IMAGE_KEY_BY_NAME.items():
        await db.execute(
            "UPDATE products SET image_key = ? WHERE name = ? AND (image_key IS NULL OR image_key = '')",
            (img_key, name),
        )

    static_img_dir = Path(__file__).resolve().parent / "static" / "product_images"
    if static_img_dir.is_dir():
        for img_file in static_img_dir.glob("*.jpg"):
            raw = img_file.read_bytes()
            if not raw:
                continue
            mime = "image/jpeg"
            if raw.startswith(b"\x89PNG"):
                mime = "image/png"
            elif raw[:4] == b"RIFF" and raw[8:12] == b"WEBP":
                mime = "image/webp"
            await db.execute(
                """
                INSERT INTO product_images (image_key, mime_type, image_data)
                VALUES (?, ?, ?)
                ON CONFLICT(image_key) DO UPDATE SET
                    mime_type = excluded.mime_type,
                    image_data = excluded.image_data,
                    updated_at = datetime('now')
                """,
                (img_file.stem, mime, raw),
            )
    await db.commit()


async def init_db(db_path: str | None = None) -> None:
    """Create tables if they do not exist and run migrations."""
    target = db_path or settings.database_path
    async with aiosqlite.connect(target) as db:
        await db.executescript(SCHEMA_SQL)
        await _ensure_migrations(db)
        await db.commit()
    _initialized_paths.add(target)


@asynccontextmanager
async def get_db(db_path: str | None = None) -> AsyncIterator[aiosqlite.Connection]:
    """Yield a configured SQLite connection with row factory enabled."""
    target = db_path or settings.database_path
    db = await aiosqlite.connect(target)
    db.row_factory = aiosqlite.Row
    await db.execute("PRAGMA foreign_keys = ON;")
    if target not in _initialized_paths:
        await db.executescript(SCHEMA_SQL)
        await _ensure_migrations(db)
        await db.commit()
        _initialized_paths.add(target)
    try:
        yield db
    finally:
        await db.close()


async def ensure_owner_seeded(db: aiosqlite.Connection, owner_id: int) -> None:
    """Seed the default Billal Store product catalog if an owner has no products yet."""
    cursor = await db.execute(
        "SELECT COUNT(*) AS cnt FROM products WHERE owner_id = ?", (owner_id,)
    )
    row = await cursor.fetchone()
    if row and row["cnt"] > 0:
        return

    await db.executemany(
        """
        INSERT INTO products (owner_id, name, category, subcategory, price, unit, image_key)
        VALUES (?, ?, ?, ?, ?, ?, ?)
        """,
        [
            (
                owner_id,
                str(item["name"]),
                str(item["category"]),
                str(item["subcategory"]),
                float(item["price"]),
                str(item["unit"]),
                str(item.get("image_key", "")),
            )
            for item in DEFAULT_PRODUCTS
        ],
    )
    await db.commit()
