"""Pydantic request and response schemas for Billal Store API."""

from __future__ import annotations

from typing import Literal, Optional

from pydantic import BaseModel, Field


class RequestOtpIn(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)


class RequestOtpOut(BaseModel):
    phone: str
    message: str
    expires_in_seconds: int
    has_pin: bool = False
    debug_otp: Optional[str] = None


class VerifyOtpIn(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)
    otp: str = Field(..., min_length=4, max_length=8)
    pin: str = Field(..., min_length=4, max_length=8)
    name: Optional[str] = None
    store_name: Optional[str] = None


class OwnerPinLoginIn(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)
    pin: str = Field(..., min_length=4, max_length=8)


class OwnerRegisterIn(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)
    pin: str = Field(..., min_length=4, max_length=8)
    name: str = Field("বিল্লাল", min_length=1, max_length=80)
    store_name: str = Field("বিল্লাল স্টোর", min_length=1, max_length=100)


class ChangePinIn(BaseModel):
    current_pin: str = Field(..., min_length=4, max_length=8)
    new_pin: str = Field(..., min_length=4, max_length=8)


class UserOut(BaseModel):
    id: int
    phone: str
    name: str
    store_name: str
    has_pin: bool = True


class VerifyOtpOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    role: str = "owner"
    user: UserOut


class CustomerLoginIn(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)
    pin: str = Field(..., min_length=4, max_length=8)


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
    image_url: str = Field("", max_length=600)
    is_active: bool = True


class ProductUpdateIn(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=120)
    category: Optional[str] = Field(None, min_length=1, max_length=60)
    subcategory: Optional[str] = Field(None, min_length=1, max_length=60)
    price: Optional[float] = Field(None, ge=0)
    unit: Optional[str] = Field(None, min_length=1, max_length=30)
    image_key: Optional[str] = Field(None, max_length=60)
    image_url: Optional[str] = Field(None, max_length=600)
    is_active: Optional[bool] = None


class ProductOut(BaseModel):
    id: int
    name: str
    category: str
    subcategory: str
    price: float
    unit: str
    image_key: str = ""
    image_url: str = ""
    is_active: bool


class ProductImageUploadIn(BaseModel):
    data_base64: str = Field(..., min_length=10)
    mime_type: str = Field("image/jpeg", max_length=40)


class ProductImageUploadOut(BaseModel):
    image_key: str
    url: str


class CategorySummaryOut(BaseModel):
    category: str
    subcategories: list[str]
    product_count: int


class CustomerIn(BaseModel):
    name: str = Field(..., min_length=1, max_length=100)
    phone: str = Field(..., min_length=10, max_length=20)
    telegram: str = Field("", max_length=80)
    preferred_channel: Literal["whatsapp", "telegram"] = "whatsapp"
    address: str = Field("", max_length=200)
    note: str = Field("", max_length=300)


class CustomerUpdateIn(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=100)
    phone: Optional[str] = Field(None, min_length=10, max_length=20)
    telegram: Optional[str] = Field(None, max_length=80)
    preferred_channel: Optional[Literal["whatsapp", "telegram"]] = None
    address: Optional[str] = Field(None, max_length=200)
    note: Optional[str] = Field(None, max_length=300)


class CustomerOut(BaseModel):
    id: int
    name: str
    phone: str
    whatsapp_phone: str
    telegram: str = ""
    preferred_channel: str = "whatsapp"
    pin_code: str = ""
    address: str
    note: str
    total_baki: float
    total_paid: float
    due_amount: float
    pending_amount: float = 0.0
    pending_payment_amount: float = 0.0
    pending_owner_count: int = 0
    pending_customer_count: int = 0
    last_activity: Optional[str] = None
    welcome_message: str = ""
    top_product_ids: list[int] = Field(default_factory=list)


class BakiCreateIn(BaseModel):
    customer_id: int
    product_id: Optional[int] = None
    product_name: Optional[str] = Field(None, max_length=120)
    category: str = Field("অন্যান্য", max_length=60)
    subcategory: str = Field("সাধারণ", max_length=60)
    unit_price: Optional[float] = Field(None, ge=0)
    quantity: float = Field(1.0, gt=0)
    note: str = Field("", max_length=200)


class BillItemIn(BaseModel):
    product_id: Optional[int] = None
    product_name: Optional[str] = Field(None, max_length=120)
    category: str = Field("অন্যান্য", max_length=60)
    subcategory: str = Field("সাধারণ", max_length=60)
    unit_price: Optional[float] = Field(None, ge=0)
    quantity: float = Field(1.0, gt=0)


class BillSubmitIn(BaseModel):
    customer_id: Optional[int] = None
    items: list[BillItemIn] = Field(..., min_length=1)
    note: str = Field("", max_length=200)


class LedgerEntryUpdateIn(BaseModel):
    product_name: Optional[str] = Field(None, min_length=1, max_length=120)
    quantity: Optional[float] = Field(None, gt=0)
    unit_price: Optional[float] = Field(None, ge=0)
    note: Optional[str] = Field(None, max_length=200)
    status: Optional[Literal["pending_customer", "approved"]] = None


class RequestEditIn(BaseModel):
    note: str = Field("", max_length=250)


class PaymentCreateIn(BaseModel):
    customer_id: int
    amount: float = Field(..., gt=0)
    note: str = Field("", max_length=200)


class CustomerPaymentIn(BaseModel):
    amount: float = Field(..., gt=0)
    method: str = Field("নগদ", max_length=40)
    note: str = Field("", max_length=200)


class LedgerEntryOut(BaseModel):
    id: int
    customer_id: int
    customer_name: str = ""
    entry_type: str
    bill_ref: str = ""
    status: str = "approved"
    created_by: str = "owner"
    product_id: Optional[int]
    product_name: str
    category: str
    subcategory: str
    quantity: float
    unit_price: float
    total_amount: float
    note: str
    customer_note: str = ""
    created_at: str


class LedgerActionOut(BaseModel):
    entry: LedgerEntryOut
    customer: CustomerOut


class BillSubmitOut(BaseModel):
    bill_ref: str
    entries: list[LedgerEntryOut]
    customer: CustomerOut
    total_amount: float
    status: str


class CustomerLedgerOut(BaseModel):
    customer: CustomerOut
    entries: list[LedgerEntryOut]
    reminder_message: str


class CustomerPortalOut(BaseModel):
    customer: CustomerOut
    store_name: str
    store_phone: str
    entries: list[LedgerEntryOut]


class CustomerAuthOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    role: str = "customer"
    store_name: str
    store_phone: str
    customer: CustomerOut


class DashboardSummaryOut(BaseModel):
    store_name: str
    total_due: float
    pending_total: float = 0.0
    pending_approvals_count: int = 0
    today_baki: float
    today_paid: float
    customers_with_due: int
    total_customers: int
    total_products: int
