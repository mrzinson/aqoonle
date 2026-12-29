import hashlib
import hmac
import logging
import re
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

from sqlalchemy import desc, or_, select
from sqlalchemy.exc import IntegrityError, OperationalError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.db.models.billing import PaymentRequest, SmsReceipt
from app.services.billing_service import activate_paid_plan
from app.services.telegram_billing_bot import (
    edit_telegram_payment_message,
    send_telegram_admin_notice,
)

logger = logging.getLogger(__name__)

OWNER_RECEIVER_LAST9: frozenset[str] = frozenset({"637930329", "659119779"})

_ALLOWED_SENDER_KEYWORDS: tuple[str, ...] = (
    "ZAAD",
    "TELESOM",
    "EDAHAB",
    "SOMTEL",
    "EVC",
    "HORMUUD",
    "WAAFI",
)

# Real Zaad incoming transfer patterns (ignores balance/footer text after sender phone):
#   [-[--ZAAD SERVICES--]-] Tix: 16191479888, Waxaad $102 ka heshay  NAME (636161606) Tar: ...
#   [-[--ZAAD SHILLING--]-] Tix: 16598047809, Waxaad SLSH3,000 ka heshay  NAME (633573829) Tar: ...
_TIX_RE = re.compile(r"\b(?:Tix|Ref|Txn|ID)\s*[:#]?\s*([A-Za-z0-9-]{6,32})", re.IGNORECASE)
_ZAAD_RE = re.compile(
    r"Waxaad\s+(?:(?:\$([\d,]+(?:\.\d+)?))|(?:SLSH|SL\.?Sh)\s*([\d,]+(?:\.\d+)?))\s+"
    r"ka\s+heshay\s+(.+?)\s*\(\s*([\d+\-\s]{7,18})\s*\)",
    re.IGNORECASE,
)
# Flexible eDahab / EVC Plus incoming patterns (ready for real SMS samples)
_GENERIC_RE = re.compile(
    r"(?:Waxaad|You\s+received)\s+(?:(?:\$([\d,]+(?:\.\d+)?))|(?:(?:SLSH|SL\.?Sh)\s*([\d,]+(?:\.\d+)?)))\s+"
    r"(?:ka\s+heshay|from)\s+(.+?)\s*(?:\(\s*([\d+\-\s]{7,18})\s*\)|([\d+\-\s]{7,18}))",
    re.IGNORECASE,
)


@dataclass(frozen=True)
class ParsedSmsReceipt:
    provider: str
    currency: str
    amount: float
    sender_phone_last9: str
    sender_name: str | None
    tx_ref: str | None


@dataclass(frozen=True)
class SmsIngestResult:
    outcome: str  # auto_approved, dry_run_match, stored_unmatched, duplicate, ignored, disabled
    payment_id: int | None = None
    receipt_id: int | None = None
    reason: str | None = None


def normalize_phone_last9(raw: str) -> str:
    digits = re.sub(r"\D", "", raw or "")
    if digits.startswith("252") and len(digits) >= 12:
        digits = digits[3:]
    digits = digits.lstrip("0")
    if len(digits) > 9:
        digits = digits[-9:]
    return digits


def is_allowed_sender(sender_header: str, body: str) -> bool:
    """Blocks spoofed SMS coming from normal subscriber 7–15 digit phone numbers."""
    hdr = (sender_header or "").strip()
    upper_hdr = hdr.upper()
    if hdr:
        digits_only = re.sub(r"\D", "", hdr)
        # Personal SIM phones have >= 7 digits and no telecom keyword -> reject immediately
        if digits_only and len(digits_only) >= 7 and not any(k in upper_hdr for k in _ALLOWED_SENDER_KEYWORDS):
            return False
        if any(k in upper_hdr for k in _ALLOWED_SENDER_KEYWORDS):
            return True
        # Shortcodes like 880 / 220 / 110 / 712 (3-6 digits)
        if digits_only and 3 <= len(digits_only) <= 6:
            return True

    upper_body = (body or "").upper()
    if not hdr:
        return "[-[--ZAAD" in upper_body or "EDAHAB" in upper_body or "EVCPLUS" in upper_body
    return False


def _detect_provider(sender_header: str, body: str) -> str | None:
    combined = f"{sender_header} {body}".upper()
    if "ZAAD" in combined or "TELESOM" in combined:
        return "zaad"
    if "EDAHAB" in combined or "SOMTEL" in combined:
        return "edahab"
    if "EVC" in combined or "HORMUUD" in combined:
        return "evc_plus"
    return None


def parse_mobile_money_sms(raw_text: str, sender_header: str = "") -> ParsedSmsReceipt | None:
    """Parses real incoming Zaad (USD/SLSH) and compatible mobile-money SMS receipts."""
    text = (raw_text or "").strip()
    if not text:
        return None

    provider = _detect_provider(sender_header, text)
    if provider is None:
        return None

    # Ignore outgoing transfers or balance-only messages
    lower_text = text.lower()
    if "ka heshay" not in lower_text and "you received" not in lower_text:
        return None

    tix_match = _TIX_RE.search(text)
    tx_ref = f"{provider}:{tix_match.group(1).strip()}" if tix_match else None

    match = _ZAAD_RE.search(text) if provider == "zaad" else _GENERIC_RE.search(text)
    if match is None:
        match = _GENERIC_RE.search(text)
    if match is None:
        return None

    usd_str = match.group(1)
    slsh_str = match.group(2)
    raw_name = (match.group(3) or "").strip()
    raw_phone = match.group(4) or (match.group(5) if match.lastindex and match.lastindex >= 5 else "")
    last9 = normalize_phone_last9(raw_phone or "")
    if len(last9) < 8 or last9 in OWNER_RECEIVER_LAST9:
        return None

    if usd_str:
        currency = "USD"
        amount = float(usd_str.replace(",", ""))
    elif slsh_str:
        currency = "SLSH"
        amount = float(slsh_str.replace(",", ""))
    else:
        return None

    if amount <= 0:
        return None

    cleaned_name = " ".join(raw_name.split())[:140] or None
    return ParsedSmsReceipt(
        provider=provider,
        currency=currency,
        amount=amount,
        sender_phone_last9=last9,
        sender_name=cleaned_name,
        tx_ref=tx_ref,
    )


def amounts_match(payment: PaymentRequest, sms_currency: str, sms_amount: float) -> bool:
    if payment.currency.upper() != sms_currency.upper():
        return False
    if sms_currency.upper() == "USD":
        return abs(sms_amount - float(payment.amount_usd)) <= 0.02
    # SLSH: allow tiny rounding / exchange variance (e.g. -1.5% to +5%)
    expected = float(payment.amount_local)
    return (expected * 0.985) <= sms_amount <= (expected * 1.05)


def compute_sms_hash(sender_header: str, raw_text: str) -> str:
    payload = f"{sender_header.strip().upper()}|{' '.join(raw_text.split())}"
    return hashlib.sha256(payload.encode("utf-8")).hexdigest()


def verify_sms_webhook_auth(
    *,
    raw_body: bytes,
    header_secret: str | None,
    signature_header: str | None,
    timestamp_header: str | None = None,
) -> bool:
    settings = get_settings()
    secret = settings.SMS_WEBHOOK_SECRET
    if not secret:
        return not settings.is_production

    if header_secret and hmac.compare_digest(header_secret.strip(), secret):
        return True

    if signature_header:
        sig = signature_header.strip()
        if sig.startswith("sha256="):
            sig = sig[7:]
        # Support both plain raw_body HMAC and android-sms-gateway (raw_body + X-Timestamp)
        signed_payload = (
            raw_body + timestamp_header.strip().encode("utf-8")
            if timestamp_header
            else raw_body
        )
        expected = hmac.new(secret.encode("utf-8"), signed_payload, hashlib.sha256).hexdigest()
        if hmac.compare_digest(sig.lower(), expected.lower()):
            return True
    return False


def _ensure_utc(dt: datetime) -> datetime:
    return dt.replace(tzinfo=UTC) if dt.tzinfo is None else dt


async def _approve_matched_payment(
    db: AsyncSession,
    *,
    payment: PaymentRequest,
    receipt: SmsReceipt,
) -> None:
    await activate_paid_plan(db, payment.user_id, payment.plan)
    payment.status = "approved"
    payment.reviewed_at = datetime.now(UTC)
    payment.admin_note = "Qorshahaaga si toos ah ayaa loo furay!"
    receipt.status = "matched"
    receipt.matched_payment_id = payment.id
    await db.commit()

    ref_line = f"Tixraac: <code>{receipt.tx_ref}</code>\n" if receipt.tx_ref else ""
    amt_str = (
        f"SL.Sh {int(round(receipt.amount)):,}"
        if receipt.currency == "SLSH"
        else f"${receipt.amount:.2f}"
    )
    await edit_telegram_payment_message(
        message_id=payment.telegram_message_id,
        updated_text=(
            f"✅ <b>AUTO-APPROVED — Request #{payment.id}</b>\n"
            f"Plan: <b>{payment.plan.upper()}</b> (${payment.amount_usd:.2f})\n"
            f"SMS: <b>{amt_str}</b> · <code>{payment.sender_phone}</code>\n"
            f"{ref_line}"
            f"⚡ <i>Verified via SMS Auto-Pay</i>"
        ),
    )


async def ingest_incoming_sms(
    db: AsyncSession,
    *,
    raw_text: str,
    sender_header: str,
    received_at: datetime | None = None,
) -> SmsIngestResult:
    settings = get_settings()
    if not settings.AUTO_PAY_ENABLED:
        return SmsIngestResult(outcome="disabled", reason="auto_pay_disabled")

    if not is_allowed_sender(sender_header, raw_text):
        logger.warning("Ignored SMS from unverified sender header: %r", sender_header[:32])
        return SmsIngestResult(outcome="ignored", reason="untrusted_sender")

    parsed = parse_mobile_money_sms(raw_text, sender_header)
    if parsed is None:
        return SmsIngestResult(outcome="ignored", reason="unrecognized_format")

    sms_hash = compute_sms_hash(sender_header, raw_text)
    if parsed.tx_ref:
        dup_filter = or_(SmsReceipt.sms_hash == sms_hash, SmsReceipt.tx_ref == parsed.tx_ref)
    else:
        dup_filter = SmsReceipt.sms_hash == sms_hash

    try:
        existing_res = await db.execute(select(SmsReceipt).where(dup_filter))
    except OperationalError:
        await db.rollback()
        existing_res = await db.execute(select(SmsReceipt).where(dup_filter))

    if existing_res.scalar_one_or_none() is not None:
        return SmsIngestResult(outcome="duplicate", reason="already_processed")

    ts = _ensure_utc(received_at) if received_at else datetime.now(UTC)
    receipt = SmsReceipt(
        tx_ref=parsed.tx_ref,
        sms_hash=sms_hash,
        provider=parsed.provider,
        currency=parsed.currency,
        amount=parsed.amount,
        sender_phone_last9=parsed.sender_phone_last9,
        sender_name=parsed.sender_name,
        sender_header=(sender_header or parsed.provider.upper())[:64],
        raw_text=raw_text[:2000],
        received_at=ts,
        status="unmatched",
    )
    db.add(receipt)
    try:
        await db.commit()
    except IntegrityError:
        await db.rollback()
        return SmsIngestResult(outcome="duplicate", reason="already_processed")
    except OperationalError:
        await db.rollback()
        db.add(receipt)
        await db.commit()
    await db.refresh(receipt)

    window_start = ts - timedelta(minutes=settings.AUTO_PAY_WINDOW_MINUTES)
    pending_res = await db.execute(
        select(PaymentRequest)
        .where(
            PaymentRequest.status == "pending",
            PaymentRequest.provider == parsed.provider,
            PaymentRequest.currency == parsed.currency,
            PaymentRequest.amount_usd <= settings.AUTO_PAY_MAX_USD,
            PaymentRequest.created_at >= window_start,
        )
        .order_by(desc(PaymentRequest.id))
    )
    candidates = list(pending_res.scalars().all())
    matched_payment: PaymentRequest | None = None
    for cand in candidates:
        if (
            normalize_phone_last9(cand.sender_phone) == parsed.sender_phone_last9
            and amounts_match(cand, parsed.currency, parsed.amount)
        ):
            matched_payment = cand
            break

    if matched_payment is None:
        return SmsIngestResult(outcome="stored_unmatched", receipt_id=receipt.id)

    if settings.AUTO_PAY_DRY_RUN:
        receipt.status = "dry_run"
        receipt.matched_payment_id = matched_payment.id
        await db.commit()
        amt_str = (
            f"SL.Sh {int(round(receipt.amount)):,}"
            if receipt.currency == "SLSH"
            else f"${receipt.amount:.2f}"
        )
        await send_telegram_admin_notice(
            f"🤖 <b>[DRY-RUN] Auto-Pay Match Found — Request #{matched_payment.id}</b>\n"
            f"SMS-kii {parsed.provider.upper()} ({amt_str} ka {parsed.sender_phone_last9}) waa sax.\n"
            f"<i>Weli lama furin — fadlan gacanta ku riix Approve.</i>"
        )
        return SmsIngestResult(
            outcome="dry_run_match",
            payment_id=matched_payment.id,
            receipt_id=receipt.id,
        )

    await _approve_matched_payment(db, payment=matched_payment, receipt=receipt)
    return SmsIngestResult(
        outcome="auto_approved",
        payment_id=matched_payment.id,
        receipt_id=receipt.id,
    )


async def try_auto_match_new_payment(db: AsyncSession, payment: PaymentRequest) -> bool:
    """Checks already-arrived unmatched SMS receipts when a user submits a payment request."""
    settings = get_settings()
    if not settings.AUTO_PAY_ENABLED or payment.status != "pending":
        return False
    if float(payment.amount_usd) > settings.AUTO_PAY_MAX_USD:
        return False

    sender_last9 = normalize_phone_last9(payment.sender_phone)
    if len(sender_last9) < 8 or sender_last9 in OWNER_RECEIVER_LAST9:
        return False

    window_start = datetime.now(UTC) - timedelta(minutes=settings.AUTO_PAY_WINDOW_MINUTES)
    res = await db.execute(
        select(SmsReceipt)
        .where(
            SmsReceipt.status == "unmatched",
            SmsReceipt.provider == payment.provider,
            SmsReceipt.currency == payment.currency,
            SmsReceipt.sender_phone_last9 == sender_last9,
            SmsReceipt.received_at >= window_start,
        )
        .order_by(desc(SmsReceipt.id))
    )
    for receipt in res.scalars().all():
        if amounts_match(payment, receipt.currency, float(receipt.amount)):
            if settings.AUTO_PAY_DRY_RUN:
                receipt.status = "dry_run"
                receipt.matched_payment_id = payment.id
                await db.commit()
                await send_telegram_admin_notice(
                    f"🤖 <b>[DRY-RUN] Pre-Paid SMS Match — Request #{payment.id}</b>\n"
                    f"Ardaygu lacagta horay ayuu u soo diray ({receipt.provider.upper()} {sender_last9}).\n"
                    f"<i>Weli lama furin (DRY_RUN=true).</i>"
                )
                return False

            await _approve_matched_payment(db, payment=payment, receipt=receipt)
            return True
    return False
