from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class PaymentSubmitRequest(BaseModel):
    plan: str = Field(..., pattern="^(starter|plus|pro)$")
    provider: str = Field(..., pattern="^(zaad|edahab|evc_plus)$")
    currency: str = Field(..., pattern="^(USD|SLSH)$")
    sender_phone: str = Field(..., min_length=6, max_length=30)


class PaymentRequestResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    plan: str
    provider: str
    currency: str
    amount_usd: float
    amount_local: float
    sender_phone: str
    receiver_phone: str
    ussd_code: str
    status: str
    admin_note: str | None = None
    created_at: datetime
    reviewed_at: datetime | None = None


class BillingStatusResponse(BaseModel):
    plan: str
    plan_name: str
    plan_price_usd: float
    remaining_usd: float
    remaining_percent: int
    is_active: bool
    is_expired: bool
    can_use_ask_ai: bool
    can_use_images: bool
    messages_used: int
    trial_messages_used_today: int
    trial_daily_limit: int
    expires_at: datetime | None = None
    days_left: int
    support_whatsapp: str
    slsh_rate: int = 14000
    active_provider: str | None = None
    latest_payment: PaymentRequestResponse | None = None
