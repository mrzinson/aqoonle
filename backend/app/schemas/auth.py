from typing import Optional
from pydantic import BaseModel, Field


class WhatsAppInitiateRequest(BaseModel):
    phone: str = Field(..., description="Phone number including country code, e.g. +25261xxxxxxx")


class WhatsAppInitiateResponse(BaseModel):
    code: str = Field(..., description="Unique verification code, e.g. A+V924185")
    session_token: str = Field(..., description="Client session token for polling/checking status")
    bot_phone: Optional[str] = Field(None, description="Aqoonle official WhatsApp bot phone number")
    whatsapp_url: str = Field(..., description="Direct deep link to open WhatsApp with pre-filled code")
    expires_in_seconds: int = 600


class WhatsAppCheckRequest(BaseModel):
    session_token: str


class WhatsAppCheckResponse(BaseModel):
    status: str  # pending, verified, expired
    verified: bool
    access_token: Optional[str] = None
    token_type: str = "bearer"
    user: Optional[dict] = None


class FirebaseLoginRequest(BaseModel):
    id_token: str


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
