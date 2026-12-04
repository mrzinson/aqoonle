import hashlib
import hmac
import secrets
import string
from datetime import UTC, datetime, timedelta
from typing import Any

import httpx
from jose import JWTError, jwt
from passlib.context import CryptContext

from app.core.config import get_settings

ALGORITHM = "HS256"
_pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


def hash_password(password: str) -> str:
    return _pwd_context.hash(password)


def verify_password(plain_password: str, hashed_password: str) -> bool:
    if not hashed_password:
        return False
    return _pwd_context.verify(plain_password, hashed_password)


def create_access_token(subject: str | Any, expires_delta: timedelta | None = None) -> str:
    settings = get_settings()
    if expires_delta:
        expire = datetime.now(UTC) + expires_delta
    else:
        expire = datetime.now(UTC) + timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)

    to_encode = {"exp": expire, "sub": str(subject), "iat": datetime.now(UTC)}
    return jwt.encode(to_encode, settings.SECRET_KEY, algorithm=ALGORITHM)


def decode_access_token(token: str) -> dict | None:
    settings = get_settings()
    try:
        payload = jwt.decode(token, settings.SECRET_KEY, algorithms=[ALGORITHM])
        return payload
    except JWTError:
        return None


def generate_whatsapp_code(length: int = 6) -> str:
    """
    Generates a cryptographically random verification code starting with 'A+V'.
    Example: A+V924816
    """
    digits = string.digits
    random_digits = "".join(secrets.choice(digits) for _ in range(length))
    return f"A+V{random_digits}"


def generate_session_token() -> str:
    return secrets.token_urlsafe(32)


def normalize_phone(raw_phone: str) -> str:
    """Normalizes phone numbers to '+<digits>' format (defaults Somali local numbers to +252)."""
    digits = "".join(ch for ch in raw_phone if ch.isdigit())
    if digits.startswith("00"):
        digits = digits[2:]
    if digits.startswith("0") and len(digits) >= 9:
        digits = "252" + digits[1:]
    elif len(digits) in (8, 9) and not digits.startswith("252"):
        digits = "252" + digits
    return f"+{digits}" if digits else ""


def verify_whatsapp_webhook_signature(
    raw_body: bytes,
    signature_header: str | None,
    app_secret: str | None,
) -> bool:
    """
    Verifies Meta WhatsApp Cloud API X-Hub-Signature-256 header.
    If WHATSAPP_APP_SECRET is not configured in development, returns True.
    In production, a missing or invalid signature is always rejected.
    """
    settings = get_settings()
    if not app_secret:
        return not settings.is_production

    if not signature_header or not signature_header.startswith("sha256="):
        return False

    expected = "sha256=" + hmac.new(
        app_secret.encode("utf-8"),
        raw_body,
        hashlib.sha256,
    ).hexdigest()
    return hmac.compare_digest(expected, signature_header)


async def verify_google_id_token(
    id_token: str,
    expected_client_id: str | None = None,
) -> dict[str, Any] | None:
    """
    Verifies a Google Sign-In ID token via Google's tokeninfo endpoint without Firebase.
    Returns token claims (sub, email, name, email_verified) or None if invalid.
    """
    if not id_token or len(id_token) < 20:
        return None

    try:
        async with httpx.AsyncClient(timeout=8.0) as client:
            resp = await client.get(
                "https://oauth2.googleapis.com/tokeninfo",
                params={"id_token": id_token},
            )
        if resp.status_code != 200:
            return None
        claims = resp.json()
    except (httpx.HTTPError, ValueError):
        return None

    if claims.get("email_verified") not in (True, "true"):
        return None

    if expected_client_id and claims.get("aud") != expected_client_id:
        return None

    if not claims.get("sub") or not claims.get("email"):
        return None

    return claims
