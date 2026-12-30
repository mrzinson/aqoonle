import time
from dataclasses import dataclass
from datetime import UTC, date, datetime, timedelta
from typing import Any

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.db.models.billing import AiUsageLog, PaymentRequest, Subscription
from app.services.telegram_billing_bot import edit_telegram_payment_message

SLSH_RATE = 14000

PLAN_RANK: dict[str, int] = {
    "free_trial": 0,
    "starter": 1,
    "plus": 2,
    "pro": 3,
}

PLANS: dict[str, dict[str, Any]] = {
    "starter": {
        "name": "Starter",
        "price_usd": 0.50,
        "duration_days": 7,
        "internal_budget_usd": 0.05,  # 10% internal cost cap (90% margin)
        "can_use_ask_ai": False,
        "can_use_images": True,
        "model_tier": "standard",
    },
    "plus": {
        "name": "Plus",
        "price_usd": 2.00,
        "duration_days": 30,
        "internal_budget_usd": 0.20,  # 10% internal cost cap (90% margin)
        "can_use_ask_ai": True,
        "can_use_images": True,
        "model_tier": "standard",
    },
    "pro": {
        "name": "Pro",
        "price_usd": 5.99,
        "duration_days": 45,
        "internal_budget_usd": 0.60,  # 10% internal cost cap (90% margin)
        "can_use_ask_ai": True,
        "can_use_images": True,
        "model_tier": "pro",
    },
}

PROVIDERS: dict[str, dict[str, Any]] = {
    "zaad": {
        "label": "Zaad",
        "receiver_phone": "637930329",
        "currencies": ["USD", "SLSH"],
        "ussd": {
            "USD": "*880*637930329*{amount}#",
            "SLSH": "*220*637930329*{amount}#",
        },
    },
    "edahab": {
        "label": "eDahab",
        "receiver_phone": "659119779",
        "currencies": ["USD", "SLSH"],
        "ussd": {
            "USD": "*110*659119779*{amount}#",
            "SLSH": "*770*659119779*{amount}#",
        },
    },
    "evc_plus": {
        "label": "EVC Plus",
        "receiver_phone": "637930329",
        "currencies": ["USD"],
        "ussd": {
            "USD": "*712*637930329*{amount}#",
        },
    },
}


def compute_ussd_and_amount(plan: str, provider: str, currency: str) -> tuple[str, float, float, str]:
    plan_cfg = PLANS.get(plan)
    if not plan_cfg:
        raise ValueError(f"Unsupported plan: {plan}")
    prov_cfg = PROVIDERS.get(provider)
    if not prov_cfg:
        raise ValueError(f"Unsupported provider: {provider}")
    if currency not in prov_cfg["currencies"]:
        raise ValueError(f"Currency {currency} is not supported for {provider}")

    rate = get_settings().SLSH_RATE
    amount_usd = float(plan_cfg["price_usd"])
    if currency == "SLSH":
        amount_local = float(int(round(amount_usd * rate)))
        amount_str = str(int(amount_local))
    else:
        amount_local = amount_usd
        amount_str = f"{amount_usd:g}"

    ussd_template = prov_cfg["ussd"][currency]
    ussd_code = ussd_template.format(amount=amount_str)
    return prov_cfg["receiver_phone"], amount_usd, amount_local, ussd_code


class _FreeTrialKeyPool:
    """Round-robin pool with per-key 429 cooldown for Free Trial Gemini API keys."""

    def __init__(self) -> None:
        self._index = 0
        self._cooldowns: dict[str, float] = {}

    def get_available_keys(self) -> tuple[list[str], int]:
        settings = get_settings()
        keys = settings.free_trial_api_keys
        if not keys:
            return [], 0

        now = time.monotonic()
        ready: list[str] = []
        soonest_wait = 9999
        for offset in range(len(keys)):
            idx = (self._index + offset) % len(keys)
            k = keys[idx]
            cd = self._cooldowns.get(k, 0.0)
            if cd <= now:
                ready.append(k)
            else:
                soonest_wait = min(soonest_wait, max(1, int(cd - now) + 1))

        if ready:
            self._index = (self._index + 1) % len(keys)
            return ready, 0
        return [], soonest_wait if soonest_wait < 9999 else 15

    def mark_rate_limited(self, key: str, cooldown_seconds: int = 45) -> None:
        self._cooldowns[key] = time.monotonic() + cooldown_seconds


free_trial_pool = _FreeTrialKeyPool()


@dataclass
class EntitlementError(Exception):
    code: str
    message: str
    retry_after_seconds: int = 0


@dataclass
class ChatEntitlement:
    plan: str
    is_free_trial: bool
    api_key: str
    candidate_keys: list[str]
    model_name: str
    max_output_tokens: int


async def get_or_create_subscription(db: AsyncSession, user_id: int) -> Subscription:
    res = await db.execute(select(Subscription).where(Subscription.user_id == user_id))
    sub = res.scalar_one_or_none()
    if sub is not None:
        return sub
    sub = Subscription(
        user_id=user_id,
        plan="free_trial",
        plan_price_usd=0.0,
        internal_budget_usd=0.0,
        internal_spent_usd=0.0,
        messages_used=0,
        trial_messages_today=0,
        trial_last_reset_date=datetime.now(UTC).date(),
    )
    db.add(sub)
    await db.commit()
    await db.refresh(sub)
    return sub


def _ensure_utc(dt: datetime | None) -> datetime | None:
    if dt is None:
        return None
    if dt.tzinfo is None:
        return dt.replace(tzinfo=UTC)
    return dt


def build_billing_snapshot(sub: Subscription) -> dict[str, Any]:
    settings = get_settings()
    now = datetime.now(UTC)
    today = now.date()

    if sub.plan == "free_trial":
        used_today = sub.trial_messages_today if sub.trial_last_reset_date == today else 0
        limit = settings.FREE_TRIAL_DAILY_LIMIT
        remaining_msgs = max(0, limit - used_today)
        pct = round((remaining_msgs / limit) * 100) if limit > 0 else 0
        return {
            "plan": "free_trial",
            "plan_name": "Free Trial",
            "plan_price_usd": 0.0,
            "remaining_usd": 0.0,
            "remaining_percent": pct,
            "is_active": remaining_msgs > 0,
            "is_expired": False,
            "can_use_ask_ai": False,
            "can_use_images": False,
            "messages_used": sub.messages_used,
            "trial_messages_used_today": used_today,
            "trial_daily_limit": limit,
            "expires_at": None,
            "days_left": 0,
            "support_whatsapp": settings.SUPPORT_WHATSAPP_NUMBER,
            "slsh_rate": settings.SLSH_RATE,
        }

    plan_cfg = PLANS.get(sub.plan, PLANS["starter"])
    expires_at = _ensure_utc(sub.expires_at)
    is_expired = expires_at is not None and expires_at <= now
    days_left = max(0, (expires_at - now).days + 1) if (expires_at and not is_expired) else 0

    if is_expired or sub.internal_budget_usd <= 0:
        ratio = 0.0
    else:
        ratio = max(0.0, min(1.0, (sub.internal_budget_usd - sub.internal_spent_usd) / sub.internal_budget_usd))

    remaining_pct = round(ratio * 100)
    remaining_usd = round(sub.plan_price_usd * ratio, 2)
    return {
        "plan": sub.plan,
        "plan_name": plan_cfg["name"],
        "plan_price_usd": sub.plan_price_usd,
        "remaining_usd": remaining_usd,
        "remaining_percent": remaining_pct,
        "is_active": (not is_expired) and ratio > 0,
        "is_expired": is_expired,
        "can_use_ask_ai": bool(plan_cfg["can_use_ask_ai"]) and not is_expired and ratio > 0,
        "can_use_images": bool(plan_cfg["can_use_images"]) and not is_expired and ratio > 0,
        "messages_used": sub.messages_used,
        "trial_messages_used_today": 0,
        "trial_daily_limit": settings.FREE_TRIAL_DAILY_LIMIT,
        "expires_at": expires_at,
        "days_left": days_left,
        "support_whatsapp": settings.SUPPORT_WHATSAPP_NUMBER,
        "slsh_rate": settings.SLSH_RATE,
    }


async def check_chat_entitlement(
    db: AsyncSession,
    user_id: int,
    *,
    has_images: bool,
    mode: str = "chat",
) -> ChatEntitlement:
    settings = get_settings()
    sub = await get_or_create_subscription(db, user_id)
    now = datetime.now(UTC)
    today: date = now.date()

    if sub.plan == "free_trial":
        if sub.trial_last_reset_date != today:
            sub.trial_messages_today = 0
            sub.trial_last_reset_date = today
            await db.commit()

        if mode == "ask_ai":
            raise EntitlementError(
                code="ask_ai_requires_plus",
                message="Ask AI waxaa loogu talagalay qorshayaasha Plus ($2) iyo Pro ($5). Fadlan u gudub Plus ama Pro!",
            )
        if has_images:
            raise EntitlementError(
                code="trial_no_images",
                message="Sawirrada waxay u furan yihiin qorshayaasha Starter, Plus, iyo Pro. Fadlan qorshe dooro.",
            )
        if sub.trial_messages_today >= settings.FREE_TRIAL_DAILY_LIMIT:
            raise EntitlementError(
                code="trial_limit_reached",
                message=(
                    f"Fariimihii bilaashka ahaa ee maanta way kaa dhammaadeen "
                    f"({settings.FREE_TRIAL_DAILY_LIMIT}/{settings.FREE_TRIAL_DAILY_LIMIT}). "
                    f"Barri sug si ay dib ugu furmaan, ama u gudub Starter ($0.50/week)!"
                ),
            )

        ready_keys, wait_sec = free_trial_pool.get_available_keys()
        if not ready_keys:
            if wait_sec > 0:
                raise EntitlementError(
                    code="trial_pool_busy",
                    message=f"Qorshaha bilaashka ah hadda waa mashquul. Fadlan sug {wait_sec} ilbiriqsi.",
                    retry_after_seconds=wait_sec,
                )
            raise EntitlementError(
                code="trial_keys_missing",
                message="Qorshaha bilaashka ah hadda waa mashquul. Fadlan wax yar kadib dib iskugu day ama u gudub Starter ($0.50).",
            )

        return ChatEntitlement(
            plan="free_trial",
            is_free_trial=True,
            api_key=ready_keys[0],
            candidate_keys=ready_keys,
            model_name=settings.GEMINI_CHAT_MODEL,
            max_output_tokens=2048,
        )

    expires_at = _ensure_utc(sub.expires_at)
    if expires_at is not None and expires_at <= now:
        raise EntitlementError(
            code="plan_expired",
            message="Qorshahaagu wuu dhacay. Fadlan dib u cusboonaysii si aad u sii wadato.",
        )
    if sub.internal_spent_usd >= sub.internal_budget_usd:
        raise EntitlementError(
            code="balance_exhausted",
            message="Hadhaagii qorshahaagu wuu dhammaaday (0%). Fadlan qorshe cusub qaado.",
        )
    if not settings.GEMINI_API_KEY:
        raise EntitlementError(
            code="server_key_missing",
            message="Adeegga AI-ga hadda cillad farsamo ayaa ku jirta. Fadlan wax yar kadib dib iskugu day.",
        )

    if mode == "ask_ai" and not bool(PLANS.get(sub.plan, {}).get("can_use_ask_ai", False)):
        raise EntitlementError(
            code="ask_ai_requires_plus",
            message="Ask AI waxaa loogu talagalay qorshayaasha Plus ($2) iyo Pro ($5). Fadlan u gudub Plus ama Pro!",
        )

    if has_images:
        model_name = settings.GEMINI_VISION_MODEL
    else:
        model_name = settings.GEMINI_PRO_MODEL if sub.plan == "pro" else settings.GEMINI_CHAT_MODEL
    max_tokens = 8192 if (sub.plan == "pro" or has_images) else 4096
    return ChatEntitlement(
        plan=sub.plan,
        is_free_trial=False,
        api_key=settings.GEMINI_API_KEY,
        candidate_keys=[settings.GEMINI_API_KEY],
        model_name=model_name,
        max_output_tokens=max_tokens,
    )


def estimate_token_cost_usd(prompt_tokens: int, output_tokens: int, model_name: str) -> float:
    lower = model_name.lower()
    if "pro" in lower and "flash" not in lower:
        in_rate, out_rate = 1.25 / 1_000_000, 10.0 / 1_000_000
    elif "lite" in lower:
        in_rate, out_rate = 0.10 / 1_000_000, 0.40 / 1_000_000
    else:
        in_rate, out_rate = 0.30 / 1_000_000, 2.50 / 1_000_000

    cost = (prompt_tokens * in_rate) + (output_tokens * out_rate)
    return max(cost, 0.00018)


async def record_chat_usage(
    db: AsyncSession,
    user_id: int,
    *,
    prompt_tokens: int,
    output_tokens: int,
    model_name: str,
    source: str = "chat",
    used_free_pool: bool | None = None,
) -> None:
    sub = await get_or_create_subscription(db, user_id)
    today = datetime.now(UTC).date()
    sub.messages_used += 1

    cost = estimate_token_cost_usd(prompt_tokens, output_tokens, model_name)
    free_pool = (
        used_free_pool
        if used_free_pool is not None
        else (sub.plan == "free_trial" and bool(get_settings().free_trial_api_keys))
    )

    if sub.plan == "free_trial":
        if sub.trial_last_reset_date != today:
            sub.trial_messages_today = 1
            sub.trial_last_reset_date = today
        else:
            sub.trial_messages_today += 1
    else:
        sub.internal_spent_usd = min(sub.internal_budget_usd, sub.internal_spent_usd + cost)

    db.add(
        AiUsageLog(
            user_id=user_id,
            source=(source or "chat")[:30],
            model_name=(model_name or "gemini-3.5-flash-lite")[:80],
            prompt_tokens=max(0, int(prompt_tokens)),
            output_tokens=max(0, int(output_tokens)),
            estimated_cost_usd=cost,
            used_free_pool=free_pool,
        )
    )
    await db.commit()


async def apply_payment_decision(
    db: AsyncSession,
    payment: PaymentRequest,
    *,
    action: str,
    channel_label: str = "Telegram",
) -> str:
    """Applies an approve/reject decision cleanly and syncs the admin Telegram message."""
    if action == "approve":
        await activate_paid_plan(db, payment.user_id, payment.plan)
        payment.status = "approved"
        payment.reviewed_at = datetime.now(UTC)
        payment.admin_note = "Qorshahaaga si guul leh ayaa loo furay!"
        await db.commit()
        await edit_telegram_payment_message(
            message_id=payment.telegram_message_id,
            updated_text=(
                f"✅ <b>APPROVED — Request #{payment.id}</b>\n"
                f"Plan: <b>{payment.plan.upper()}</b> (${payment.amount_usd:.2f})\n"
                f"Sender: <code>{payment.sender_phone}</code>\n"
                f"<i>Reviewed via {channel_label}</i>"
            ),
        )
        return "approved"

    if action == "reject":
        payment.status = "rejected"
        payment.reviewed_at = datetime.now(UTC)
        payment.admin_note = (
            "Lacagta lagaama hayo, fadlan soo dir ama la xidhiidh caawinta."
        )
        await db.commit()
        await edit_telegram_payment_message(
            message_id=payment.telegram_message_id,
            updated_text=(
                f"❌ <b>REJECTED — Request #{payment.id}</b>\n"
                f"Plan: <b>{payment.plan.upper()}</b> (${payment.amount_usd:.2f})\n"
                f"Sender: <code>{payment.sender_phone}</code>\n"
                f"<i>Reviewed via {channel_label}</i>"
            ),
        )
        return "rejected"

    raise ValueError(f"Unsupported payment decision: {action}")


async def activate_paid_plan(db: AsyncSession, user_id: int, plan: str) -> Subscription:
    cfg = PLANS[plan]
    sub = await get_or_create_subscription(db, user_id)
    now = datetime.now(UTC)
    old_expires = _ensure_utc(sub.expires_at)
    is_old_active = (
        sub.plan != "free_trial"
        and old_expires is not None
        and old_expires > now
        and sub.internal_spent_usd < sub.internal_budget_usd
    )

    carryover_budget = 0.0
    if is_old_active and PLAN_RANK.get(plan, 0) >= PLAN_RANK.get(sub.plan, 0):
        carryover_budget = max(0.0, sub.internal_budget_usd - sub.internal_spent_usd)

    duration = int(cfg["duration_days"])
    if is_old_active and plan == sub.plan and old_expires is not None:
        new_expires = old_expires + timedelta(days=duration)
    else:
        new_expires = now + timedelta(days=duration)

    sub.plan = plan
    sub.plan_price_usd = float(cfg["price_usd"])
    sub.internal_budget_usd = float(cfg["internal_budget_usd"]) + carryover_budget
    sub.internal_spent_usd = 0.0
    sub.starter_exams_used = 0
    sub.started_at = now
    sub.expires_at = new_expires
    await db.commit()
    await db.refresh(sub)
    return sub
