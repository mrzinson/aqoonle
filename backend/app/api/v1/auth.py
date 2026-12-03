import logging
import urllib.parse
from datetime import UTC, datetime, timedelta
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, Request, Response, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.security import (
    create_access_token,
    decode_access_token,
    generate_session_token,
    generate_whatsapp_code,
)
from app.db.models.user import User
from app.db.models.verification import WhatsAppVerification
from app.db.session import get_db
from app.schemas.auth import (
    WhatsAppCheckRequest,
    WhatsAppCheckResponse,
    WhatsAppInitiateRequest,
    WhatsAppInitiateResponse,
)
from app.schemas.user import UserResponse

logger = logging.getLogger(__name__)
settings = get_settings()

router = APIRouter(prefix="/auth", tags=["Authentication"])


async def get_current_user(
    request: Request,
    db: Annotated[AsyncSession, Depends(get_db)],
) -> User:
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Fadlan soo gal si aad u sii wadato (Authentication required)",
        )
    token = auth_header.split(" ")[1]
    payload = decode_access_token(token)
    if not payload or "sub" not in payload:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token-ku wuu dhacay ama ma shaqaynayo (Invalid token)",
        )
    user_id = int(payload["sub"])
    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()
    if not user or not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Akoonka lama helin ama waa la xiray",
        )
    return user


@router.post("/whatsapp/initiate", response_model=WhatsAppInitiateResponse)
async def initiate_whatsapp_verification(
    data: WhatsAppInitiateRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """
    Step 1: Student submits phone number.
    Server generates an 'A+V******' verification code and return a pre-filled WhatsApp deep-link.
    """
    clean_phone = data.phone.strip().replace(" ", "").replace("-", "")
    code = generate_whatsapp_code()
    session_token = generate_session_token()
    expires_at = datetime.now(UTC) + timedelta(minutes=10)

    # Save pending verification
    verification = WhatsAppVerification(
        phone=clean_phone,
        code=code,
        session_token=session_token,
        status="pending",
        expires_at=expires_at,
    )
    db.add(verification)
    await db.commit()

    bot_number = settings.WHATSAPP_BOT_NUMBER or "252610000000"
    encoded_text = urllib.parse.quote(code)
    whatsapp_url = f"https://wa.me/{bot_number}?text={encoded_text}"

    return WhatsAppInitiateResponse(
        code=code,
        session_token=session_token,
        bot_phone=bot_number,
        whatsapp_url=whatsapp_url,
        expires_in_seconds=600,
    )


@router.get("/whatsapp/webhook")
async def verify_webhook_hub(
    hub_mode: Annotated[str | None, Query(alias="hub.mode")] = None,
    hub_verify_token: Annotated[str | None, Query(alias="hub.verify_token")] = None,
    hub_challenge: Annotated[str | None, Query(alias="hub.challenge")] = None,
):
    """
    WhatsApp Cloud API verification handshake.
    """
    if hub_mode == "subscribe" and hub_verify_token == settings.WHATSAPP_VERIFY_TOKEN:
        logger.info("WhatsApp webhook verified successfully.")
        return Response(content=hub_challenge, media_type="text/plain")
    raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Verification token mismatch")


@router.post("/whatsapp/webhook")
async def receive_whatsapp_message(
    request: Request,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """
    Step 2: Receives incoming WhatsApp messages from WhatsApp Business API or webhook provider.
    When a student sends their 'A+V******' code, the server verifies them instantly.
    """
    try:
        payload = await request.json()
    except (ValueError, TypeError):
        return {"status": "ignored", "reason": "invalid_json"}

    # Extract message body and sender phone (flexible for WhatsApp Cloud API & standard bot gateways)
    message_text: str | None = None
    sender_phone: str | None = None

    # Standard WhatsApp Cloud API structure
    if "entry" in payload:
        try:
            changes = payload["entry"][0]["changes"][0]["value"]
            if "messages" in changes:
                msg = changes["messages"][0]
                if msg.get("type") == "text":
                    message_text = msg["text"]["body"].strip()
                sender_phone = msg.get("from")
        except (IndexError, KeyError):
            pass
    # Custom / Direct bot gateway structure (e.g. { "phone": "...", "message": "A+V..." })
    elif "message" in payload and "phone" in payload:
        message_text = str(payload["message"]).strip()
        sender_phone = str(payload["phone"]).strip()

    if not message_text or not message_text.upper().startswith("A+V"):
        return {"status": "ignored", "reason": "not_verification_code"}

    code = message_text.upper()
    now = datetime.now(UTC)

    # Find matching pending verification
    stmt = select(WhatsAppVerification).where(
        WhatsAppVerification.code == code,
        WhatsAppVerification.status == "pending",
        WhatsAppVerification.expires_at > now,
    )
    result = await db.execute(stmt)
    verification = result.scalar_one_or_none()

    if not verification:
        logger.warning(f"Verification code {code} not found or expired.")
        return {"status": "failed", "reason": "code_not_found_or_expired"}

    # Find or create User
    phone_to_use = sender_phone or verification.phone
    user_stmt = select(User).where(User.phone == phone_to_use)
    user_result = await db.execute(user_stmt)
    user = user_result.scalar_one_or_none()

    if not user:
        user = User(
            phone=phone_to_use,
            language="so",
            is_active=True,
        )
        db.add(user)
        await db.flush()

    # Mark verification as verified
    verification.status = "verified"
    verification.user_id = user.id
    verification.verified_at = now
    await db.commit()

    logger.info(f"Student phone {phone_to_use} verified successfully via WhatsApp.")
    return {"status": "success", "user_id": user.id}


@router.post("/whatsapp/check", response_model=WhatsAppCheckResponse)
async def check_whatsapp_verification(
    data: WhatsAppCheckRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """
    Step 3: Flutter app polls / checks if verification completed.
    Returns JWT access token when verified.
    """
    stmt = select(WhatsAppVerification).where(WhatsAppVerification.session_token == data.session_token)
    result = await db.execute(stmt)
    verification = result.scalar_one_or_none()

    if not verification:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Session-ka lama helin")

    if verification.status == "verified" and verification.user_id:
        user_stmt = select(User).where(User.id == verification.user_id)
        user_result = await db.execute(user_stmt)
        user = user_result.scalar_one_or_none()

        if user:
            access_token = create_access_token(subject=user.id)
            user_data = {
                "id": user.id,
                "phone": user.phone,
                "email": user.email,
                "name": user.name,
                "curriculum": user.curriculum,
                "state": user.state,
                "grade": user.grade,
                "language": user.language,
            }
            return WhatsAppCheckResponse(
                status="verified",
                verified=True,
                access_token=access_token,
                user=user_data,
            )

    # Check if expired
    if datetime.now(UTC) > verification.expires_at:
        verification.status = "expired"
        await db.commit()
        return WhatsAppCheckResponse(status="expired", verified=False)

    return WhatsAppCheckResponse(status="pending", verified=False)


@router.get("/me", response_model=UserResponse)
async def get_my_profile(current_user: Annotated[User, Depends(get_current_user)]):
    """
    Returns current authenticated student's profile.
    """
    return current_user
