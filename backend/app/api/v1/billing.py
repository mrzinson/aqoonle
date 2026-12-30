import json
import logging
import re
from datetime import UTC, datetime
from typing import Annotated, Any
from urllib.parse import parse_qs

from fastapi import APIRouter, Depends, Header, HTTPException, Request, status
from sqlalchemy import desc, select
from sqlalchemy.exc import OperationalError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.auth import get_current_user
from app.core.config import get_settings
from app.db.models.billing import PaymentRequest
from app.db.models.user import User
from app.db.session import get_db
from app.schemas.billing import (
    BillingStatusResponse,
    PaymentRequestResponse,
    PaymentSubmitRequest,
)
from app.services.billing_service import (
    PLAN_RANK,
    activate_paid_plan,
    build_billing_snapshot,
    compute_ussd_and_amount,
    get_or_create_subscription,
)
from app.services.sms_autopay_service import (
    ingest_incoming_sms,
    try_auto_match_new_payment,
    verify_sms_webhook_auth,
)
from app.services.telegram_billing_bot import (
    answer_and_update_telegram_callback,
    send_payment_approval_message,
)

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/billing", tags=["Billing & Plans"])


@router.get("/status", response_model=BillingStatusResponse)
async def get_billing_status(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    sub = await get_or_create_subscription(db, current_user.id)
    snapshot = build_billing_snapshot(sub)

    latest_res = await db.execute(
        select(PaymentRequest)
        .where(PaymentRequest.user_id == current_user.id)
        .order_by(desc(PaymentRequest.id))
        .limit(1)
    )
    latest_payment = latest_res.scalar_one_or_none()

    active_provider: str | None = None
    if sub.plan != "free_trial":
        if latest_payment is not None and latest_payment.status == "approved":
            active_provider = latest_payment.provider
        else:
            approved_res = await db.execute(
                select(PaymentRequest.provider)
                .where(
                    PaymentRequest.user_id == current_user.id,
                    PaymentRequest.status == "approved",
                )
                .order_by(desc(PaymentRequest.id))
                .limit(1)
            )
            active_provider = approved_res.scalar_one_or_none()

    snapshot["active_provider"] = active_provider
    snapshot["latest_payment"] = (
        PaymentRequestResponse.model_validate(latest_payment) if latest_payment else None
    )
    return BillingStatusResponse(**snapshot)


@router.get("/payments", response_model=list[PaymentRequestResponse])
async def list_my_payments(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    res = await db.execute(
        select(PaymentRequest)
        .where(PaymentRequest.user_id == current_user.id)
        .order_by(desc(PaymentRequest.id))
        .limit(15)
    )
    return list(res.scalars().all())


@router.post("/payments", response_model=PaymentRequestResponse, status_code=status.HTTP_201_CREATED)
async def submit_manual_payment(
    data: PaymentSubmitRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    sub = await get_or_create_subscription(db, current_user.id)
    snap = build_billing_snapshot(sub)
    if (
        sub.plan != "free_trial"
        and snap["is_active"]
        and PLAN_RANK.get(data.plan, 0) < PLAN_RANK.get(sub.plan, 0)
    ):
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=f"Waxaad ku jirtaa {snap['plan_name']} Plan oo firfircoon. Ma dooran kartid qorshe ka hooseeya.",
        )

    try:
        receiver_phone, amount_usd, amount_local, ussd_code = compute_ussd_and_amount(
            data.plan, data.provider, data.currency
        )
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=str(exc),
        ) from exc

    payment = PaymentRequest(
        user_id=current_user.id,
        plan=data.plan,
        provider=data.provider,
        currency=data.currency,
        amount_usd=amount_usd,
        amount_local=amount_local,
        sender_phone=data.sender_phone.strip(),
        receiver_phone=receiver_phone,
        ussd_code=ussd_code,
        status="pending",
    )
    db.add(payment)
    try:
        await db.commit()
    except OperationalError:
        await db.rollback()
        db.add(payment)
        await db.commit()
    await db.refresh(payment)

    auto_matched = await try_auto_match_new_payment(db, payment)
    if not auto_matched:
        tg_msg_id = await send_payment_approval_message(
            payment_id=payment.id,
            student_name=current_user.name or "Student",
            student_contact=current_user.phone or current_user.email or f"user#{current_user.id}",
            plan=payment.plan,
            provider=payment.provider,
            currency=payment.currency,
            amount_usd=payment.amount_usd,
            amount_local=payment.amount_local,
            sender_phone=payment.sender_phone,
            receiver_phone=payment.receiver_phone,
        )
        if tg_msg_id is not None:
            payment.telegram_message_id = tg_msg_id
            await db.commit()
    await db.refresh(payment)

    return payment


async def process_telegram_callback(db: AsyncSession, cq: dict[str, Any]) -> None:
    """Processes a Telegram callback_query (Approve / Reject) for both webhook and dev poller."""
    cq_id = str(cq.get("id") or "")
    data_str = str(cq.get("data") or "")
    msg_obj = cq.get("message") or {}
    chat_id = (msg_obj.get("chat") or {}).get("id")
    message_id = msg_obj.get("message_id")

    if ":" not in data_str:
        return
    action, raw_id = data_str.split(":", 1)
    try:
        payment_id = int(raw_id)
    except ValueError:
        return

    res = await db.execute(select(PaymentRequest).where(PaymentRequest.id == payment_id))
    payment = res.scalar_one_or_none()
    if payment is None:
        await answer_and_update_telegram_callback(
            callback_query_id=cq_id,
            chat_id=chat_id,
            message_id=message_id,
            alert_text="Payment request not found.",
        )
        return

    if payment.status != "pending":
        await answer_and_update_telegram_callback(
            callback_query_id=cq_id,
            chat_id=chat_id,
            message_id=message_id,
            alert_text=f"Already {payment.status}.",
        )
        return

    if action == "approve":
        await activate_paid_plan(db, payment.user_id, payment.plan)
        payment.status = "approved"
        payment.reviewed_at = datetime.now(UTC)
        payment.admin_note = "Qorshahaaga si guul leh ayaa loo furay!"
        await db.commit()

        await answer_and_update_telegram_callback(
            callback_query_id=cq_id,
            chat_id=chat_id,
            message_id=message_id,
            alert_text=f"✅ Approved #{payment.id}",
            updated_text=(
                f"✅ <b>APPROVED — Request #{payment.id}</b>\n"
                f"Plan: <b>{payment.plan.upper()}</b> (${payment.amount_usd:.2f})\n"
                f"Sender: <code>{payment.sender_phone}</code>"
            ),
        )
    elif action == "reject":
        payment.status = "rejected"
        payment.reviewed_at = datetime.now(UTC)
        payment.admin_note = (
            "Lacagta lagaama hayo, fadlan soo dir ama la xidhiidh caawinta."
        )
        await db.commit()

        await answer_and_update_telegram_callback(
            callback_query_id=cq_id,
            chat_id=chat_id,
            message_id=message_id,
            alert_text=f"❌ Rejected #{payment.id}",
            updated_text=(
                f"❌ <b>REJECTED — Request #{payment.id}</b>\n"
                f"Plan: <b>{payment.plan.upper()}</b> (${payment.amount_usd:.2f})\n"
                f"Sender: <code>{payment.sender_phone}</code>"
            ),
        )


@router.post("/telegram/webhook")
async def telegram_billing_webhook(
    request: Request,
    db: Annotated[AsyncSession, Depends(get_db)],
    x_telegram_bot_api_secret_token: Annotated[str | None, Header()] = None,
):
    """Handles Approve / Reject inline button callbacks from the admin Telegram bot."""
    settings = get_settings()
    if settings.TELEGRAM_WEBHOOK_SECRET:
        if x_telegram_bot_api_secret_token != settings.TELEGRAM_WEBHOOK_SECRET:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Invalid Telegram secret.")

    payload: dict[str, Any] = await request.json()
    cq = payload.get("callback_query")
    if isinstance(cq, dict):
        await process_telegram_callback(db, cq)
    return {"ok": True}


_last_sms_gateway_heartbeat: datetime | None = None


def get_last_sms_gateway_heartbeat() -> datetime | None:
    return _last_sms_gateway_heartbeat


def _parse_sms_webhook_payload(raw_body: bytes, content_type: str = "") -> dict[str, Any]:
    """Parses JSON or MacroDroid unescaped-newline JSON / form payloads safely."""
    text = raw_body.decode("utf-8", errors="replace").strip()
    if not text:
        return {}

    # 1. Strict JSON
    try:
        data = json.loads(text)
        if isinstance(data, dict):
            return data
    except json.JSONDecodeError:
        pass

    # 2. Lenient JSON (handles unescaped \n / \r / \t inside MacroDroid [sms_message])
    try:
        data = json.loads(text, strict=False)
        if isinstance(data, dict):
            return data
    except json.JSONDecodeError:
        pass

    # 3. Form-urlencoded fallback
    if "application/x-www-form-urlencoded" in content_type.lower() or (
        not text.startswith("{") and "=" in text
    ):
        qs = parse_qs(text, keep_blank_values=True)
        return {k: v[0] for k, v in qs.items() if v}

    # 4. Last-resort extraction if unescaped double-quotes existed inside [sms_message]
    sender_m = re.search(r'"sender"\s*:\s*"([^"]*)"', text)
    msg_m = re.search(r'"message"\s*:\s*"(.*)"\s*\}\s*$', text, re.DOTALL)
    if msg_m:
        return {
            "sender": sender_m.group(1) if sender_m else "",
            "message": msg_m.group(1),
        }
    return {}


@router.post("/sms-webhook")
async def sms_gateway_webhook(
    request: Request,
    db: Annotated[AsyncSession, Depends(get_db)],
    x_webhook_secret: Annotated[str | None, Header()] = None,
    x_signature: Annotated[str | None, Header()] = None,
    x_timestamp: Annotated[str | None, Header()] = None,
):
    """Receives forwarded mobile-money SMS from Android SMS Gateway / MacroDroid."""
    global _last_sms_gateway_heartbeat
    raw_body = await request.body()
    if not verify_sms_webhook_auth(
        raw_body=raw_body,
        header_secret=x_webhook_secret,
        signature_header=x_signature,
        timestamp_header=x_timestamp,
    ):
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Invalid SMS webhook secret.")

    _last_sms_gateway_heartbeat = datetime.now(UTC)
    payload = _parse_sms_webhook_payload(raw_body, request.headers.get("content-type", ""))
    inner = payload.get("payload") if isinstance(payload.get("payload"), dict) else payload

    raw_text = str(
        inner.get("message") or inner.get("text") or inner.get("body") or payload.get("message") or ""
    )
    sender_header = str(
        inner.get("phoneNumber")
        or inner.get("sender")
        or inner.get("from")
        or payload.get("sender")
        or ""
    )

    received_at: datetime | None = None
    raw_ts = inner.get("receivedAt") or payload.get("receivedAt")
    if isinstance(raw_ts, str) and raw_ts.strip():
        try:
            received_at = datetime.fromisoformat(raw_ts.replace("Z", "+00:00"))
        except ValueError:
            received_at = None

    result = await ingest_incoming_sms(
        db,
        raw_text=raw_text,
        sender_header=sender_header,
        received_at=received_at,
    )
    return {
        "ok": True,
        "outcome": result.outcome,
        "payment_id": result.payment_id,
        "receipt_id": result.receipt_id,
        "reason": result.reason,
    }


@router.post("/sms-heartbeat")
async def sms_gateway_heartbeat(
    request: Request,
    x_webhook_secret: Annotated[str | None, Header()] = None,
    x_signature: Annotated[str | None, Header()] = None,
    x_timestamp: Annotated[str | None, Header()] = None,
):
    """Lightweight liveness ping from the Android SMS gateway phone."""
    global _last_sms_gateway_heartbeat
    raw_body = await request.body()
    if not verify_sms_webhook_auth(
        raw_body=raw_body,
        header_secret=x_webhook_secret,
        signature_header=x_signature,
        timestamp_header=x_timestamp,
    ):
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Invalid SMS webhook secret.")

    _last_sms_gateway_heartbeat = datetime.now(UTC)
    return {"ok": True, "last_seen": _last_sms_gateway_heartbeat.isoformat()}
