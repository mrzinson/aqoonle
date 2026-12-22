import logging
import time
import urllib.parse
from datetime import UTC, datetime, timedelta
from typing import Annotated

import httpx
from fastapi import APIRouter, Depends, HTTPException, Query, Request, Response, status
from fastapi.responses import HTMLResponse
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.rate_limit import SlidingWindowRateLimiter
from app.core.security import (
    create_access_token,
    decode_access_token,
    generate_session_token,
    generate_whatsapp_code,
    hash_password,
    normalize_phone,
    verify_google_id_token,
    verify_password,
    verify_whatsapp_webhook_signature,
)
from app.db.models.chat import ChatMessage, ChatThread
from app.db.models.exam import ExamAttempt
from app.db.models.user import User
from app.db.models.verification import WhatsAppVerification
from app.db.session import get_db
from app.schemas.auth import (
    AuthResponse,
    GoogleAuthRequest,
    LoginRequest,
    SignupRequest,
    WhatsAppCheckRequest,
    WhatsAppCheckResponse,
    WhatsAppInitiateRequest,
    WhatsAppInitiateResponse,
)
from app.schemas.user import OnboardingCompleteRequest, UserResponse

logger = logging.getLogger(__name__)
settings = get_settings()

router = APIRouter(prefix="/auth", tags=["Authentication"])

_signup_limiter = SlidingWindowRateLimiter(max_requests=8, window_seconds=60, key_prefix="auth:signup")
_login_limiter = SlidingWindowRateLimiter(max_requests=10, window_seconds=60, key_prefix="auth:login")
_whatsapp_limiter = SlidingWindowRateLimiter(max_requests=6, window_seconds=60, key_prefix="auth:wa")
# Anti-spam tracker for users sending non-code messages to the bot
_wa_non_code_notified: dict[str, float] = {}
_wa_invalid_reply_history: dict[str, list[float]] = {}


def _allow_wa_non_code_notice(sender_phone: str) -> bool:
    """Reply at most once per 24h to non-code messages, then ignore silently."""
    now = time.monotonic()
    key = sender_phone.lstrip("+")
    last = _wa_non_code_notified.get(key)
    if last is not None and (now - last) < 86400.0:
        return False
    _wa_non_code_notified[key] = now
    return True


def _allow_wa_invalid_reply(sender_phone: str) -> bool:
    """Allow at most 2 invalid/help replies per 10 minutes per phone to stop bot spam."""
    now = time.monotonic()
    key = sender_phone.lstrip("+")
    recent = [t for t in _wa_invalid_reply_history.get(key, []) if now - t < 600.0]
    if len(recent) >= 2:
        _wa_invalid_reply_history[key] = recent
        return False
    recent.append(now)
    _wa_invalid_reply_history[key] = recent
    return True


async def get_current_user(
    request: Request,
    db: Annotated[AsyncSession, Depends(get_db)],
) -> User:
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication required.",
        )
    token = auth_header.split(" ", 1)[1]
    payload = decode_access_token(token)
    if not payload or "sub" not in payload:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired token.",
        )
    try:
        user_id = int(payload["sub"])
    except (ValueError, TypeError) as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid token subject.",
        ) from exc

    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()
    if not user or not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Account not found or disabled.",
        )
    return user


@router.post(
    "/signup",
    response_model=AuthResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(_signup_limiter)],
)
async def signup_with_password(
    data: SignupRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """Register a new student using Phone + Password or Email + Password."""
    normalized_phone = normalize_phone(data.phone) if data.phone and data.phone.strip() else None
    normalized_email = data.email.strip().lower() if data.email and data.email.strip() else None

    if normalized_phone:
        if len(normalized_phone) < 10:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="Enter a valid phone number.",
            )
        existing = await db.execute(select(User).where(User.phone == normalized_phone))
        if existing.scalar_one_or_none():
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="An account with this phone number already exists.",
            )

    if normalized_email:
        if "@" not in normalized_email or "." not in normalized_email.split("@")[-1]:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="Enter a valid email address.",
            )
        existing = await db.execute(select(User).where(User.email == normalized_email))
        if existing.scalar_one_or_none():
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="An account with this email already exists.",
            )

    user = User(
        name=data.name.strip(),
        phone=normalized_phone,
        email=normalized_email,
        password_hash=hash_password(data.password),
        auth_provider="phone" if normalized_phone else "email",
        language="en",
        accepted_terms=False,
        is_active=True,
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)

    token = create_access_token(subject=user.id)
    return AuthResponse(
        access_token=token,
        is_new_user=True,
        user=UserResponse.model_validate(user),
    )


@router.post(
    "/login",
    response_model=AuthResponse,
    dependencies=[Depends(_login_limiter)],
)
async def login_with_password(
    data: LoginRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """Authenticate an existing student using Phone + Password or Email + Password."""
    user: User | None = None

    if data.phone and data.phone.strip():
        normalized_phone = normalize_phone(data.phone)
        res = await db.execute(select(User).where(User.phone == normalized_phone))
        user = res.scalar_one_or_none()
    elif data.email and data.email.strip():
        normalized_email = data.email.strip().lower()
        res = await db.execute(select(User).where(User.email == normalized_email))
        user = res.scalar_one_or_none()

    if not user or not user.password_hash or not verify_password(data.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid phone/email or password.",
        )

    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Account is disabled.",
        )

    token = create_access_token(subject=user.id)
    return AuthResponse(
        access_token=token,
        is_new_user=not user.accepted_terms,
        user=UserResponse.model_validate(user),
    )


@router.get("/config")
async def get_public_auth_config():
    """Public auth configuration (OAuth client IDs, no secrets)."""
    return {
        "google_client_id": settings.GOOGLE_CLIENT_ID or "",
    }


@router.post(
    "/google",
    response_model=AuthResponse,
    dependencies=[Depends(_login_limiter)],
)
async def login_with_google(
    data: GoogleAuthRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """Verify a Google Sign-In ID token directly (no Firebase required)."""
    claims = await verify_google_id_token(
        id_token=data.id_token,
        expected_client_id=settings.GOOGLE_CLIENT_ID,
    )
    if not claims:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or unverified Google token.",
        )

    google_sub = str(claims["sub"])
    email = str(claims["email"]).strip().lower()
    name = claims.get("name")

    res = await db.execute(select(User).where(User.google_sub == google_sub))
    user = res.scalar_one_or_none()

    is_new = False
    if not user:
        res_by_email = await db.execute(select(User).where(User.email == email))
        user = res_by_email.scalar_one_or_none()
        if user:
            user.google_sub = google_sub
            if not user.name and name:
                user.name = name
        else:
            is_new = True
            user = User(
                email=email,
                google_sub=google_sub,
                name=name or "Student",
                auth_provider="google",
                language="en",
                accepted_terms=False,
                is_active=True,
            )
            db.add(user)
        await db.commit()
        await db.refresh(user)

    token = create_access_token(subject=user.id)
    return AuthResponse(
        access_token=token,
        is_new_user=is_new or not user.accepted_terms,
        user=UserResponse.model_validate(user),
    )


@router.post(
    "/whatsapp/initiate",
    response_model=WhatsAppInitiateResponse,
    dependencies=[Depends(_whatsapp_limiter)],
)
async def initiate_whatsapp_verification(
    data: WhatsAppInitiateRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """
    Step 1: Student taps Continue with WhatsApp (or optionally supplies phone).
    Server generates an 'A+V******' verification code and returns a pre-filled WhatsApp deep link.
    """
    raw_phone = (data.phone or "").strip()
    if raw_phone:
        clean_phone = normalize_phone(raw_phone)
        if len(clean_phone) < 10:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="Enter a valid phone number including country code.",
            )
    else:
        clean_phone = "pending_auto"

    code = generate_whatsapp_code()
    session_token = generate_session_token()
    expires_at = datetime.now(UTC) + timedelta(minutes=10)

    verification = WhatsAppVerification(
        phone=clean_phone,
        code=code,
        session_token=session_token,
        status="pending",
        expires_at=expires_at,
    )
    db.add(verification)
    await db.commit()

    bot_number = (settings.WHATSAPP_BOT_NUMBER or "252610000000").lstrip("+")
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
    """WhatsApp Cloud API webhook verification handshake."""
    if hub_mode == "subscribe" and hub_verify_token == settings.WHATSAPP_VERIFY_TOKEN:
        logger.info("WhatsApp webhook verified successfully.")
        return Response(content=hub_challenge or "", media_type="text/plain")
    raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Verification token mismatch")


async def _post_whatsapp_graph(payload: dict) -> bool:
    if not settings.WHATSAPP_API_TOKEN or not settings.WHATSAPP_PHONE_NUMBER_ID:
        logger.warning(
            "WhatsApp reply skipped: WHATSAPP_API_TOKEN or WHATSAPP_PHONE_NUMBER_ID is not configured."
        )
        return False
    url = f"https://graph.facebook.com/v21.0/{settings.WHATSAPP_PHONE_NUMBER_ID}/messages"
    try:
        async with httpx.AsyncClient(timeout=6.0) as client:
            resp = await client.post(
                url,
                headers={"Authorization": f"Bearer {settings.WHATSAPP_API_TOKEN}"},
                json=payload,
            )
            if resp.status_code >= 400:
                logger.warning(
                    "WhatsApp Graph API error (%s): %s",
                    resp.status_code,
                    resp.text[:300],
                )
                return False
            return True
    except httpx.HTTPError as exc:
        logger.warning("Failed to send WhatsApp Cloud API message: %s", exc)
        return False


async def _send_whatsapp_reaction(recipient_phone: str, message_id: str | None, emoji: str) -> None:
    if not message_id or not recipient_phone:
        return
    await _post_whatsapp_graph(
        {
            "messaging_product": "whatsapp",
            "recipient_type": "individual",
            "to": recipient_phone.lstrip("+"),
            "type": "reaction",
            "reaction": {"message_id": message_id, "emoji": emoji},
        }
    )


async def _send_whatsapp_verified_cta(recipient_phone: str) -> None:
    """Sends a free 24h-window interactive CTA button (with text fallback) returning to Aqoonle."""
    base = (settings.API_BASE_URL or "https://aqoonle.onrender.com").rstrip("/")
    return_url = f"{base}/v1/auth/whatsapp/return"
    sent = await _post_whatsapp_graph(
        {
            "messaging_product": "whatsapp",
            "recipient_type": "individual",
            "to": recipient_phone.lstrip("+"),
            "type": "interactive",
            "interactive": {
                "type": "cta_url",
                "body": {
                    "text": (
                        "Waad ku guulaysatay inaad xaqiijiso akoonkaaga *Aqoonle*!\n\n"
                        "Taabo badhanka hoose si aad app-ka ugu noqoto hadda."
                    )
                },
                "action": {
                    "name": "cta_url",
                    "parameters": {
                        "display_text": "Ku noqo Aqoonle",
                        "url": return_url,
                    },
                },
            },
        }
    )
    if not sent:
        await _post_whatsapp_graph(
            {
                "messaging_product": "whatsapp",
                "to": recipient_phone.lstrip("+"),
                "type": "text",
                "text": {
                    "body": (
                        "Waad ku guulaysatay inaad xaqiijiso akoonkaaga *Aqoonle*!\n"
                        f"Ku noqo app-ka halkan: {return_url}"
                    )
                },
            }
        )


async def _send_whatsapp_invalid_or_help(recipient_phone: str, *, is_code_attempt: bool) -> None:
    text = (
        "Koodhkan xaqiijinta wuu khaldan yahay ama wuu dhacay.\n"
        "Fadlan ku noqo app-ka Aqoonle oo mar kale taabo *Continue with WhatsApp* si aad koodh cusub u hesho, "
        "ama la hadal kooxda caawinta Aqoonle:"
        if is_code_attempt
        else "Fariintaadu ma aha koodh xaqiijin ah. Bot-kan waxaa loogu talagalay inuu aqbalo koodhka "
        "xaqiijinta Aqoonle oo keliya (tusaale A+V...).\n\n"
        "Soo dir koodh sax ah ama la hadal kooxda caawinta Aqoonle:"
    )
    to_number = recipient_phone.lstrip("+")
    await _post_whatsapp_graph(
        {
            "messaging_product": "whatsapp",
            "to": to_number,
            "type": "text",
            "text": {"body": text},
        }
    )
    await _post_whatsapp_graph(
        {
            "messaging_product": "whatsapp",
            "to": to_number,
            "type": "contacts",
            "contacts": [
                {
                    "name": {
                        "formatted_name": "Aqoonle Support",
                        "first_name": "Aqoonle",
                        "last_name": "Support",
                    },
                    "phones": [
                        {
                            "phone": "+252659119779",
                            "type": "WORK",
                            "wa_id": "252659119779",
                        }
                    ],
                }
            ],
        }
    )


@router.get("/whatsapp/return", response_class=HTMLResponse)
async def whatsapp_return_redirect():
    """Redirects the student from WhatsApp CTA button straight back into the Aqoonle app."""
    html = """<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Aqoonle</title>
  <style>
    body { font-family: -apple-system, sans-serif; display:flex; min-height:100vh; align-items:center; justify-content:center; margin:0; background:#0F0F10; color:#fff; text-align:center; padding:24px; }
    .btn { display:inline-block; margin-top:16px; padding:14px 26px; border-radius:14px; background:#FF7A45; color:#fff; text-decoration:none; font-weight:700; }
  </style>
  <script>
    window.onload = function() { window.location.href = "aqoonle://verified"; };
  </script>
</head>
<body>
  <div>
    <h2>Waad ku guulaysatay!</h2>
    <p>Ku noqo app-ka Aqoonle si aad u sii wadato.</p>
    <a class="btn" href="aqoonle://verified">Fur Aqoonle</a>
  </div>
</body>
</html>"""
    return HTMLResponse(content=html)


@router.post("/whatsapp/webhook")
async def receive_whatsapp_message(
    request: Request,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """
    Step 2: Receives incoming WhatsApp messages from Meta Cloud API.
    Verifies X-Hub-Signature-256 when WHATSAPP_APP_SECRET is configured.
    """
    raw_body = await request.body()
    signature = request.headers.get("X-Hub-Signature-256")
    if not verify_whatsapp_webhook_signature(raw_body, signature, settings.WHATSAPP_APP_SECRET):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Invalid WhatsApp webhook signature.",
        )

    try:
        payload = await request.json()
    except (ValueError, TypeError):
        return {"status": "ignored", "reason": "invalid_json"}

    message_text: str | None = None
    sender_phone: str | None = None
    message_id: str | None = None
    has_incoming_message = False

    if "entry" in payload:
        try:
            changes = payload["entry"][0]["changes"][0]["value"]
            if "messages" in changes and changes["messages"]:
                has_incoming_message = True
                msg = changes["messages"][0]
                message_id = msg.get("id")
                sender_phone = msg.get("from")
                if msg.get("type") == "text":
                    message_text = msg["text"]["body"].strip()
        except (IndexError, KeyError, TypeError):
            pass
    elif "message" in payload and "phone" in payload and not settings.is_production:
        has_incoming_message = True
        message_text = str(payload["message"]).strip()
        sender_phone = str(payload["phone"]).strip()

    if not has_incoming_message or not sender_phone:
        return {"status": "ignored", "reason": "no_incoming_message"}

    bot_clean = (settings.WHATSAPP_BOT_NUMBER or "").lstrip("+")
    if bot_clean and sender_phone.lstrip("+") == bot_clean:
        return {"status": "ignored", "reason": "self_echo"}

    if not message_text or not message_text.upper().startswith("A+V"):
        if _allow_wa_non_code_notice(sender_phone):
            await _send_whatsapp_reaction(sender_phone, message_id, "❌")
            await _send_whatsapp_invalid_or_help(sender_phone, is_code_attempt=False)
        return {"status": "ignored", "reason": "not_verification_code"}

    code = message_text.upper()
    now = datetime.now(UTC)

    stmt = select(WhatsAppVerification).where(
        WhatsAppVerification.code == code,
        WhatsAppVerification.status == "pending",
        WhatsAppVerification.expires_at > now,
    )
    result = await db.execute(stmt)
    verification = result.scalar_one_or_none()

    if not verification:
        existing_res = await db.execute(
            select(WhatsAppVerification).where(WhatsAppVerification.code == code)
        )
        existing = existing_res.scalar_one_or_none()
        if existing and existing.status == "verified":
            logger.info("WhatsApp verification code already used.")
            if _allow_wa_invalid_reply(sender_phone):
                await _send_whatsapp_reaction(sender_phone, message_id, "❌")
                await _post_whatsapp_graph(
                    {
                        "messaging_product": "whatsapp",
                        "to": sender_phone.lstrip("+"),
                        "type": "text",
                        "text": {
                            "body": (
                                "Koodhkan xaqiijinta horey ayaa loo isticmaalay.\n"
                                "Fadlan ku noqo app-ka Aqoonle oo taabo *Continue with WhatsApp* "
                                "si aad koodh cusub u hesho."
                            )
                        },
                    }
                )
            return {"status": "failed", "reason": "code_already_used"}

        logger.warning("WhatsApp verification code not found or expired.")
        if _allow_wa_invalid_reply(sender_phone):
            await _send_whatsapp_reaction(sender_phone, message_id, "❌")
            await _send_whatsapp_invalid_or_help(sender_phone, is_code_attempt=True)
        return {"status": "failed", "reason": "code_not_found_or_expired"}

    phone_to_use = normalize_phone(sender_phone)
    user_result = await db.execute(select(User).where(User.phone == phone_to_use))
    user = user_result.scalar_one_or_none()

    if not user:
        user = User(
            phone=phone_to_use,
            auth_provider="whatsapp",
            language="en",
            accepted_terms=False,
            is_active=True,
        )
        db.add(user)
        await db.flush()

    verification.phone = phone_to_use
    verification.status = "verified"
    verification.user_id = user.id
    verification.verified_at = now
    await db.commit()

    await _send_whatsapp_reaction(sender_phone, message_id, "✅")
    await _send_whatsapp_verified_cta(sender_phone)
    logger.info("Student verified via WhatsApp (user_id=%s).", user.id)
    return {"status": "success", "user_id": user.id}


@router.post("/whatsapp/check", response_model=WhatsAppCheckResponse)
async def check_whatsapp_verification(
    data: WhatsAppCheckRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """Step 3: Mobile app checks if WhatsApp verification completed and receives a JWT."""
    stmt = select(WhatsAppVerification).where(WhatsAppVerification.session_token == data.session_token)
    result = await db.execute(stmt)
    verification = result.scalar_one_or_none()

    if not verification:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Verification session not found.")

    if verification.status == "verified" and verification.user_id:
        user_result = await db.execute(select(User).where(User.id == verification.user_id))
        user = user_result.scalar_one_or_none()
        if user:
            access_token = create_access_token(subject=user.id)
            return WhatsAppCheckResponse(
                status="verified",
                verified=True,
                access_token=access_token,
                user=UserResponse.model_validate(user),
            )

    expires_at = (
        verification.expires_at.replace(tzinfo=UTC)
        if verification.expires_at.tzinfo is None
        else verification.expires_at
    )
    if datetime.now(UTC) > expires_at:
        verification.status = "expired"
        await db.commit()
        return WhatsAppCheckResponse(status="expired", verified=False)

    return WhatsAppCheckResponse(status="pending", verified=False)


@router.post("/onboarding", response_model=UserResponse)
async def complete_onboarding(
    data: OnboardingCompleteRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """Saves mandatory curriculum, grade, age, and Terms of Use acceptance."""
    if not data.accepted_terms:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="You must accept the Terms of Use to complete onboarding.",
        )

    current_user.curriculum = data.curriculum
    current_user.state = data.state if data.curriculum == "somalia_federal" else None
    current_user.grade = data.grade
    current_user.age = data.age
    current_user.accepted_terms = True
    current_user.accepted_terms_at = datetime.now(UTC)

    await db.commit()
    await db.refresh(current_user)
    return current_user


@router.get("/me", response_model=UserResponse)
async def get_my_profile(current_user: Annotated[User, Depends(get_current_user)]):
    """Returns current authenticated student's profile."""
    return current_user


@router.delete("/me", status_code=status.HTTP_204_NO_CONTENT)
async def delete_my_account(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """Permanently deletes the authenticated student's account (Apple Store requirement)."""
    await db.delete(current_user)
    await db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


class ChangePasswordRequest(BaseModel):
    current_password: str = Field(..., min_length=1, max_length=128)
    new_password: str = Field(..., min_length=6, max_length=128)


@router.post("/change-password", status_code=status.HTTP_200_OK)
async def change_password(
    data: ChangePasswordRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """Changes password for accounts that have a password set."""
    if not current_user.password_hash:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Akoonkan wuxuu ku xidhan yahay WhatsApp ama Google (password ma laha).",
        )
    if not verify_password(data.current_password, current_user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Password-ka hadda jira wuu khaldan yahay.",
        )
    current_user.password_hash = hash_password(data.new_password)
    await db.commit()
    return {"status": "ok", "message": "Password-ka si guul leh ayaa loo beddelay."}


@router.get("/me/export")
async def export_my_study_data(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """Exports the student's profile, chat history, and exam attempts as JSON."""
    threads_res = await db.execute(
        select(ChatThread).where(ChatThread.user_id == current_user.id).order_by(ChatThread.id)
    )
    threads_out = []
    for t in threads_res.scalars().all():
        msgs_res = await db.execute(
            select(ChatMessage).where(ChatMessage.thread_id == t.id).order_by(ChatMessage.id)
        )
        threads_out.append(
            {
                "id": t.id,
                "title": t.title,
                "created_at": t.created_at.isoformat() if t.created_at else None,
                "messages": [
                    {
                        "role": m.role,
                        "content": m.content,
                        "created_at": m.created_at.isoformat() if m.created_at else None,
                    }
                    for m in msgs_res.scalars().all()
                ],
            }
        )

    attempts_res = await db.execute(
        select(ExamAttempt).where(ExamAttempt.user_id == current_user.id).order_by(ExamAttempt.id)
    )
    attempts_out = [
        {
            "exam_id": a.exam_id,
            "score": a.score,
            "started_at": a.started_at.isoformat() if a.started_at else None,
            "finished_at": a.finished_at.isoformat() if a.finished_at else None,
        }
        for a in attempts_res.scalars().all()
    ]

    return {
        "exported_at": datetime.now(UTC).isoformat(),
        "profile": {
            "id": current_user.id,
            "name": current_user.name,
            "email": current_user.email,
            "phone": current_user.phone,
            "curriculum": current_user.curriculum,
            "state": current_user.state,
            "grade": current_user.grade,
            "age": current_user.age,
            "language": current_user.language,
        },
        "chat_threads": threads_out,
        "exam_attempts": attempts_out,
    }
