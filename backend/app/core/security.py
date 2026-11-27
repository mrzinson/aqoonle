import secrets
import string
from datetime import datetime, timedelta, timezone
from typing import Any, Optional
from jose import jwt, JWTError
from app.core.config import get_settings

ALGORITHM = "HS256"


def create_access_token(subject: str | Any, expires_delta: Optional[timedelta] = None) -> str:
    settings = get_settings()
    if expires_delta:
        expire = datetime.now(timezone.utc) + expires_delta
    else:
        expire = datetime.now(timezone.utc) + timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    
    to_encode = {"exp": expire, "sub": str(subject)}
    return jwt.encode(to_encode, settings.SECRET_KEY, algorithm=ALGORITHM)


def decode_access_token(token: str) -> Optional[dict]:
    settings = get_settings()
    try:
        payload = jwt.decode(token, settings.SECRET_KEY, algorithms=[ALGORITHM])
        return payload
    except JWTError:
        return None


def generate_whatsapp_code(length: int = 6) -> str:
    """
    Generates a secure verification code starting with 'A+V'
    Example: A+V924816
    """
    digits = string.digits
    random_digits = "".join(secrets.choice(digits) for _ in range(length))
    return f"A+V{random_digits}"


def generate_session_token() -> str:
    return secrets.token_urlsafe(32)
