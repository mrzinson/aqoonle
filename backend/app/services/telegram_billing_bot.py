import logging
from typing import Any

import httpx

from app.core.config import get_settings

logger = logging.getLogger(__name__)


def _format_amount(currency: str, amount_usd: float, amount_local: float) -> str:
    if currency == "SLSH":
        return f"SL.Sh {int(round(amount_local)):,}"
    return f"${amount_usd:.2f}"


async def send_payment_approval_message(
    *,
    payment_id: int,
    student_name: str,
    student_contact: str,
    plan: str,
    provider: str,
    currency: str,
    amount_usd: float,
    amount_local: float,
    sender_phone: str,
    receiver_phone: str,
) -> int | None:
    """Sends a formatted payment request with Copy Number, Approve, and Reject inline buttons."""
    settings = get_settings()
    token = settings.TELEGRAM_BOT_TOKEN
    chat_id = settings.TELEGRAM_ADMIN_CHAT_ID
    if not token or not chat_id:
        logger.info("Telegram billing bot not configured; payment #%s queued in DB.", payment_id)
        return None

    amount_text = _format_amount(currency, amount_usd, amount_local)
    provider_label = {"zaad": "Zaad", "edahab": "eDahab", "evc_plus": "EVC Plus"}.get(provider, provider)
    text = (
        f"💳 <b>Aqoonle Payment Request #{payment_id}</b>\n\n"
        f"👤 <b>Ardayga:</b> {student_name}\n"
        f"🪪 <b>Account:</b> <code>{student_contact}</code>\n"
        f"📦 <b>Qorshaha:</b> {plan.upper()} (${amount_usd:.2f})\n"
        f"📱 <b>Adeegga:</b> {provider_label} ({currency})\n"
        f"💰 <b>Lacagta:</b> {amount_text}\n"
        f"📥 <b>Loo diray:</b> <code>{receiver_phone}</code>\n"
        f"📤 <b>Laga soo diray:</b> <code>{sender_phone}</code>\n\n"
        f"⏳ <i>Status: Pending Review</i>"
    )

    reply_markup: dict[str, Any] = {
        "inline_keyboard": [
            [
                {
                    "text": f"📋 Copy Number ({sender_phone})",
                    "copy_text": {"text": sender_phone},
                }
            ],
            [
                {"text": "✅ Approve", "callback_data": f"approve:{payment_id}"},
                {"text": "❌ Reject", "callback_data": f"reject:{payment_id}"},
            ],
        ]
    }

    url = f"https://api.telegram.org/bot{token}/sendMessage"
    try:
        async with httpx.AsyncClient(timeout=8.0) as client:
            resp = await client.post(
                url,
                json={
                    "chat_id": chat_id,
                    "text": text,
                    "parse_mode": "HTML",
                    "reply_markup": reply_markup,
                },
            )
            if resp.status_code == 200:
                data = resp.json()
                return (data.get("result") or {}).get("message_id")
            logger.warning("Telegram sendMessage failed (%s): %s", resp.status_code, resp.text[:200])
    except Exception as exc:
        logger.warning("Telegram notification error: %s", exc)
    return None


async def answer_and_update_telegram_callback(
    *,
    callback_query_id: str,
    chat_id: int | str | None,
    message_id: int | None,
    alert_text: str,
    updated_text: str | None = None,
) -> None:
    settings = get_settings()
    token = settings.TELEGRAM_BOT_TOKEN
    if not token:
        return
    try:
        async with httpx.AsyncClient(timeout=8.0) as client:
            await client.post(
                f"https://api.telegram.org/bot{token}/answerCallbackQuery",
                json={"callback_query_id": callback_query_id, "text": alert_text},
            )
            if chat_id is not None and message_id is not None and updated_text:
                await client.post(
                    f"https://api.telegram.org/bot{token}/editMessageText",
                    json={
                        "chat_id": chat_id,
                        "message_id": message_id,
                        "text": updated_text,
                        "parse_mode": "HTML",
                    },
                )
    except Exception as exc:
        logger.warning("Telegram callback update failed: %s", exc)


async def send_telegram_admin_notice(text: str) -> int | None:
    """Sends a plain HTML notification message to the admin Telegram chat."""
    settings = get_settings()
    token = settings.TELEGRAM_BOT_TOKEN
    chat_id = settings.TELEGRAM_ADMIN_CHAT_ID
    if not token or not chat_id:
        return None
    try:
        async with httpx.AsyncClient(timeout=8.0) as client:
            resp = await client.post(
                f"https://api.telegram.org/bot{token}/sendMessage",
                json={
                    "chat_id": chat_id,
                    "text": text,
                    "parse_mode": "HTML",
                },
            )
            if resp.status_code == 200:
                return (resp.json().get("result") or {}).get("message_id")
    except Exception as exc:
        logger.warning("Telegram admin notice failed: %s", exc)
    return None


async def edit_telegram_payment_message(
    *,
    message_id: int | None,
    updated_text: str,
) -> None:
    """Replaces an existing payment approval message (removing inline Approve/Reject buttons)."""
    settings = get_settings()
    token = settings.TELEGRAM_BOT_TOKEN
    chat_id = settings.TELEGRAM_ADMIN_CHAT_ID
    if not token or not chat_id:
        return
    if message_id is None:
        await send_telegram_admin_notice(updated_text)
        return
    try:
        async with httpx.AsyncClient(timeout=8.0) as client:
            resp = await client.post(
                f"https://api.telegram.org/bot{token}/editMessageText",
                json={
                    "chat_id": chat_id,
                    "message_id": message_id,
                    "text": updated_text,
                    "parse_mode": "HTML",
                },
            )
            if resp.status_code != 200:
                await send_telegram_admin_notice(updated_text)
    except Exception as exc:
        logger.warning("Telegram editMessageText failed: %s", exc)
