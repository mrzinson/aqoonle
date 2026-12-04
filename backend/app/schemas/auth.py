from pydantic import BaseModel, Field, model_validator

from app.schemas.user import UserResponse


class SignupRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    phone: str | None = Field(None, max_length=30)
    email: str | None = Field(None, max_length=255)
    password: str = Field(..., min_length=6, max_length=128)

    @model_validator(mode="after")
    def validate_phone_or_email(self) -> "SignupRequest":
        if not (self.phone and self.phone.strip()) and not (self.email and self.email.strip()):
            raise ValueError("Provide either a phone number or an email address.")
        return self


class LoginRequest(BaseModel):
    phone: str | None = Field(None, max_length=30)
    email: str | None = Field(None, max_length=255)
    password: str = Field(..., min_length=1, max_length=128)

    @model_validator(mode="after")
    def validate_identifier(self) -> "LoginRequest":
        if not (self.phone and self.phone.strip()) and not (self.email and self.email.strip()):
            raise ValueError("Provide either a phone number or an email address.")
        return self


class GoogleAuthRequest(BaseModel):
    id_token: str = Field(..., min_length=20)


class AuthResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    is_new_user: bool = False
    user: UserResponse


class WhatsAppInitiateRequest(BaseModel):
    phone: str = Field(..., description="Phone number including country code, e.g. +25261xxxxxxx")


class WhatsAppInitiateResponse(BaseModel):
    code: str = Field(..., description="Unique verification code, e.g. A+V924185")
    session_token: str = Field(..., description="Client session token for polling/checking status")
    bot_phone: str | None = Field(None, description="Aqoonle official WhatsApp bot phone number")
    whatsapp_url: str = Field(..., description="Direct deep link to open WhatsApp with pre-filled code")
    expires_in_seconds: int = 600


class WhatsAppCheckRequest(BaseModel):
    session_token: str


class WhatsAppCheckResponse(BaseModel):
    status: str  # pending, verified, expired
    verified: bool
    access_token: str | None = None
    token_type: str = "bearer"
    user: UserResponse | None = None
