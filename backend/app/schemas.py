"""Pydantic request and response schemas for Billal Store API."""

from __future__ import annotations

from typing import Optional

from pydantic import BaseModel, Field


class RequestOtpIn(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)


class RequestOtpOut(BaseModel):
    phone: str
    message: str
    expires_in_seconds: int
    debug_otp: Optional[str] = None


class VerifyOtpIn(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)
    otp: str = Field(..., min_length=4, max_length=8)
    name: Optional[str] = None
    store_name: Optional[str] = None


class UserOut(BaseModel):
    id: int
    phone: str
    name: str
    store_name: str


class VerifyOtpOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserOut


class UpdateProfileIn(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=80)
    store_name: Optional[str] = Field(None, min_length=1, max_length=100)


class ProductIn(BaseModel):
    name: str = Field(..., min_length=1, max_length=120)
    category: str = Field(..., min_length=1, max_length=60)
    subcategory: str = Field("সাধারণ", min_length=1, max_length=60)
    price: float = Field(..., ge=0)
    unit: str = Field("পিস", min_length=1, max_length=30)
    image_key: str = Field("", max_length=60)
    is_active: bool = True


class ProductUpdateIn(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=120)
    category: Optional[str] = Field(None, min_length=1, max_length=60)
    subcategory: Optional[str] = Field(None, min_length=1, max_length=60)
    price: Optional[float] = Field(None, ge=0)
    unit: Optional[str] = Field(None, min_length=1, max_length=30)
    image_key: Optional[str] = Field(None, max_length=60)
    is_active: Optional[bool] = None


class ProductOut(BaseModel):
    id: int
    name: str
    category: str
    subcategory: str
    price: float
    unit: str
    image_key: str = ""
    is_active: bool


class CategorySummaryOut(BaseModel):
    category: str
    subcategories: list[str]
    product_count: int


class CustomerIn(BaseModel):
    name: str = Field(..., min_length=1, max_length=100)
    phone: str = Field(..., min_length=10, max_length=20)
    address: str = Field("", max_length=200)
    note: str = Field("", max_length=300)


class CustomerUpdateIn(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=100)
    phone: Optional[str] = Field(None, min_length=10, max_length=20)
    address: Optional[str] = Field(None, max_length=200)
    note: Optional[str] = Field(None, max_length=300)


class CustomerOut(BaseModel):
    id: int
    name: str
    phone: str
    whatsapp_phone: str
    address: str
    note: str
    total_baki: float
    total_paid: float
    due_amount: float
    last_activity: Optional[str] = None


class BakiCreateIn(BaseModel):
    customer_id: int
    product_id: Optional[int] = None
    product_name: Optional[str] = Field(None, max_length=120)
    category: str = Field("অন্যান্য", max_length=60)
    subcategory: str = Field("সাধারণ", max_length=60)
    unit_price: Optional[float] = Field(None, ge=0)
    quantity: float = Field(1.0, gt=0)
    note: str = Field("", max_length=200)


class PaymentCreateIn(BaseModel):
    customer_id: int
    amount: float = Field(..., gt=0)
    note: str = Field("", max_length=200)


class LedgerEntryOut(BaseModel):
    id: int
    customer_id: int
    entry_type: str
    product_id: Optional[int]
    product_name: str
    category: str
    subcategory: str
    quantity: float
    unit_price: float
    total_amount: float
    note: str
    created_at: str


class LedgerActionOut(BaseModel):
    entry: LedgerEntryOut
    customer: CustomerOut


class CustomerLedgerOut(BaseModel):
    customer: CustomerOut
    entries: list[LedgerEntryOut]
    reminder_message: str


class DashboardSummaryOut(BaseModel):
    store_name: str
    total_due: float
    today_baki: float
    today_paid: float
    customers_with_due: int
    total_customers: int
    total_products: int
