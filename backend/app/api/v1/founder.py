import hashlib
import hmac
import logging
import time
from datetime import UTC, datetime, timedelta
from typing import Annotated, Any, Literal

import httpx
from fastapi import APIRouter, Depends, Header, HTTPException, Query, Request, status
from pydantic import BaseModel
from sqlalchemy import desc, func, or_, select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.billing import get_last_sms_gateway_heartbeat
from app.core.config import get_settings
from app.db.models.billing import AiUsageLog, PaymentRequest, SmsReceipt, Subscription
from app.db.models.book import Book, Page
from app.db.models.exam import Exam, Question
from app.db.models.user import User
from app.db.session import get_db
from app.services.billing_service import apply_payment_decision
from app.services.rag_service import QDRANT_COLLECTION

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/founder", tags=["Founder"])


class PaymentDecisionRequest(BaseModel):
    action: Literal["approve", "reject"]


def verify_founder_signature(
    *,
    method: str,
    path_and_query: str,
    raw_body: bytes,
    timestamp_header: str | None,
    signature_header: str | None,
    secret_header: str | None,
) -> bool:
    """Validates Founder API calls using HMAC-SHA256 over canonical request + timestamp."""
    settings = get_settings()
    secret = (settings.SMS_WEBHOOK_SECRET or "").strip()
    if not secret:
        return not settings.is_production

    if secret_header and hmac.compare_digest(secret_header.strip(), secret):
        return True

    if not timestamp_header or not signature_header:
        return False

    ts_str = timestamp_header.strip()
    try:
        ts_val = int(ts_str)
    except ValueError:
        return False

    if abs(int(time.time()) - ts_val) > 300:
        return False

    sig = signature_header.strip()
    if sig.startswith("sha256="):
        sig = sig[7:]

    canonical = f"{method.upper()}\n{path_and_query}\n{ts_str}\n".encode() + raw_body
    expected = hmac.new(secret.encode("utf-8"), canonical, hashlib.sha256).hexdigest()
    return hmac.compare_digest(sig.lower(), expected.lower())


async def _require_founder_auth(
    request: Request,
    x_webhook_secret: Annotated[str | None, Header()] = None,
    x_signature: Annotated[str | None, Header()] = None,
    x_timestamp: Annotated[str | None, Header()] = None,
) -> None:
    raw_body = await request.body()
    path_and_query = request.url.path
    if request.url.query:
        path_and_query = f"{path_and_query}?{request.url.query}"

    if not verify_founder_signature(
        method=request.method,
        path_and_query=path_and_query,
        raw_body=raw_body,
        timestamp_header=x_timestamp,
        signature_header=x_signature,
        secret_header=x_webhook_secret,
    ):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Invalid founder credentials.",
        )


def _ensure_utc(dt: datetime | None) -> datetime | None:
    if dt is None:
        return None
    return dt.replace(tzinfo=UTC) if dt.tzinfo is None else dt


def _period_cutoff(days: int) -> datetime:
    now = datetime.now(UTC)
    if days <= 1:
        return datetime(now.year, now.month, now.day, tzinfo=UTC)
    return now - timedelta(days=days)


@router.get("/dashboard", dependencies=[Depends(_require_founder_auth)])
async def founder_dashboard(
    db: Annotated[AsyncSession, Depends(get_db)],
    days: int = Query(default=30, ge=1, le=3650),
) -> dict[str, Any]:
    now = datetime.now(UTC)
    today_start = _period_cutoff(1)
    cutoff = _period_cutoff(days)

    # 1. Approved payments breakdown
    approved_res = await db.execute(
        select(PaymentRequest).where(PaymentRequest.status == "approved")
    )
    approved_rows = approved_res.scalars().all()

    total_usd_all = 0.0
    today_usd = 0.0
    period_usd = 0.0
    period_approved_count = 0

    by_provider: dict[str, dict[str, Any]] = {
        "zaad_usd": {"label": "Zaad USD", "count": 0, "usd": 0.0, "local": 0.0, "currency": "USD"},
        "zaad_slsh": {"label": "Zaad SL.Sh", "count": 0, "usd": 0.0, "local": 0.0, "currency": "SLSH"},
        "edahab": {"label": "eDahab", "count": 0, "usd": 0.0, "local": 0.0, "currency": "USD/SLSH"},
        "evc_plus": {"label": "EVC Plus", "count": 0, "usd": 0.0, "local": 0.0, "currency": "USD"},
    }
    by_plan: dict[str, dict[str, Any]] = {
        "starter": {"label": "Starter ($0.50)", "count": 0, "usd": 0.0},
        "plus": {"label": "Plus ($2.00)", "count": 0, "usd": 0.0},
        "pro": {"label": "Pro ($5.99)", "count": 0, "usd": 0.0},
    }

    for p in approved_rows:
        ts = _ensure_utc(p.reviewed_at or p.created_at) or now
        usd_val = float(p.amount_usd or 0.0)
        local_val = float(p.amount_local or 0.0)
        total_usd_all += usd_val
        if ts >= today_start:
            today_usd += usd_val
        if ts >= cutoff:
            period_usd += usd_val
            period_approved_count += 1
            prov_key = (
                "zaad_slsh"
                if p.provider == "zaad" and p.currency.upper() == "SLSH"
                else ("zaad_usd" if p.provider == "zaad" else p.provider)
            )
            if prov_key in by_provider:
                by_provider[prov_key]["count"] += 1
                by_provider[prov_key]["usd"] = round(by_provider[prov_key]["usd"] + usd_val, 2)
                by_provider[prov_key]["local"] = round(by_provider[prov_key]["local"] + local_val, 2)
            if p.plan in by_plan:
                by_plan[p.plan]["count"] += 1
                by_plan[p.plan]["usd"] = round(by_plan[p.plan]["usd"] + usd_val, 2)

    # 2. Gemini AI Cost Ledger
    usage_res = await db.execute(
        select(
            AiUsageLog.model_name,
            AiUsageLog.source,
            AiUsageLog.used_free_pool,
            func.count(AiUsageLog.id),
            func.coalesce(func.sum(AiUsageLog.prompt_tokens), 0),
            func.coalesce(func.sum(AiUsageLog.output_tokens), 0),
            func.coalesce(func.sum(AiUsageLog.estimated_cost_usd), 0.0),
        )
        .where(AiUsageLog.created_at >= cutoff)
        .group_by(AiUsageLog.model_name, AiUsageLog.source, AiUsageLog.used_free_pool)
    )

    paid_ai_cost = 0.0
    free_ai_cost = 0.0
    total_prompt_tokens = 0
    total_output_tokens = 0
    total_ai_requests = 0
    model_agg: dict[tuple[str, bool], dict[str, Any]] = {}
    source_agg: dict[str, dict[str, Any]] = {}

    for model_name, src, free_pool, cnt, p_tok, o_tok, cost_sum in usage_res.all():
        req_n = int(cnt or 0)
        p_n = int(p_tok or 0)
        o_n = int(o_tok or 0)
        c_val = float(cost_sum or 0.0)
        is_free = bool(free_pool)

        total_ai_requests += req_n
        total_prompt_tokens += p_n
        total_output_tokens += o_n
        if is_free:
            free_ai_cost += c_val
        else:
            paid_ai_cost += c_val

        m_key = (str(model_name), is_free)
        m_bucket = model_agg.setdefault(
            m_key,
            {
                "model": str(model_name),
                "used_free_pool": is_free,
                "requests": 0,
                "prompt_tokens": 0,
                "output_tokens": 0,
                "cost_usd": 0.0,
            },
        )
        m_bucket["requests"] += req_n
        m_bucket["prompt_tokens"] += p_n
        m_bucket["output_tokens"] += o_n
        m_bucket["cost_usd"] += c_val

        s_bucket = source_agg.setdefault(
            str(src),
            {"source": str(src), "requests": 0, "cost_usd": 0.0},
        )
        s_bucket["requests"] += req_n
        s_bucket["cost_usd"] += c_val

    for bucket in model_agg.values():
        bucket["cost_usd"] = round(bucket["cost_usd"], 5)
    for bucket in source_agg.values():
        bucket["cost_usd"] = round(bucket["cost_usd"], 5)

    legacy_sub_spent_res = await db.execute(
        select(func.coalesce(func.sum(Subscription.internal_spent_usd), 0.0))
    )
    legacy_sub_spent = float(legacy_sub_spent_res.scalar() or 0.0)

    # 3. Users & Plan counts
    total_users = int((await db.execute(select(func.count(User.id)))).scalar() or 0)
    new_users_period = int(
        (await db.execute(select(func.count(User.id)).where(User.created_at >= cutoff))).scalar() or 0
    )

    sub_rows = (await db.execute(select(Subscription))).scalars().all()
    plan_counts = {"free_trial": 0, "starter": 0, "plus": 0, "pro": 0, "expired": 0}
    for sub in sub_rows:
        exp = _ensure_utc(sub.expires_at)
        if sub.plan != "free_trial" and exp is not None and exp <= now:
            plan_counts["expired"] += 1
        elif sub.plan in plan_counts:
            plan_counts[sub.plan] += 1
        else:
            plan_counts["free_trial"] += 1
    # Users without Subscription rows count toward Free Trial
    unassigned_trial = max(0, total_users - len(sub_rows))
    plan_counts["free_trial"] += unassigned_trial

    # 4. Pending & Recent Payments
    pending_res = await db.execute(
        select(PaymentRequest, User)
        .join(User, User.id == PaymentRequest.user_id)
        .where(PaymentRequest.status == "pending")
        .order_by(desc(PaymentRequest.id))
        .limit(30)
    )
    pending_payments = [
        {
            "id": pr.id,
            "user_id": u.id,
            "user_name": u.name or "Student",
            "user_contact": u.phone or u.email or "",
            "plan": pr.plan,
            "provider": pr.provider,
            "currency": pr.currency,
            "amount_usd": round(float(pr.amount_usd), 2),
            "amount_local": round(float(pr.amount_local), 2),
            "sender_phone": pr.sender_phone,
            "receiver_phone": pr.receiver_phone,
            "created_at": (_ensure_utc(pr.created_at) or now).isoformat(),
        }
        for pr, u in pending_res.all()
    ]

    recent_res = await db.execute(
        select(PaymentRequest, User)
        .join(User, User.id == PaymentRequest.user_id)
        .where(PaymentRequest.status != "pending")
        .order_by(desc(PaymentRequest.id))
        .limit(15)
    )
    recent_payments = [
        {
            "id": pr.id,
            "user_name": u.name or "Student",
            "plan": pr.plan,
            "provider": pr.provider,
            "currency": pr.currency,
            "amount_usd": round(float(pr.amount_usd), 2),
            "amount_local": round(float(pr.amount_local), 2),
            "sender_phone": pr.sender_phone,
            "status": pr.status,
            "created_at": (_ensure_utc(pr.reviewed_at or pr.created_at) or now).isoformat(),
        }
        for pr, u in recent_res.all()
    ]

    net_profit = period_usd - paid_ai_cost
    margin_pct = round((net_profit / period_usd) * 100.0, 1) if period_usd > 0 else 0.0

    return {
        "period_days": days,
        "generated_at": now.isoformat(),
        "revenue": {
            "period_usd": round(period_usd, 2),
            "today_usd": round(today_usd, 2),
            "all_time_usd": round(total_usd_all, 2),
            "approved_count": period_approved_count,
            "pending_count": len(pending_payments),
            "by_provider": list(by_provider.values()),
            "by_plan": list(by_plan.values()),
        },
        "ai_cost": {
            "paid_cost_usd": round(paid_ai_cost, 5),
            "free_pool_cost_usd": round(free_ai_cost, 5),
            "total_cost_usd": round(paid_ai_cost + free_ai_cost, 5),
            "legacy_sub_spent_usd": round(legacy_sub_spent, 5),
            "prompt_tokens": total_prompt_tokens,
            "output_tokens": total_output_tokens,
            "total_requests": total_ai_requests,
            "by_model": sorted(model_agg.values(), key=lambda x: x["cost_usd"], reverse=True),
            "by_source": sorted(source_agg.values(), key=lambda x: x["cost_usd"], reverse=True),
        },
        "profit": {
            "gross_revenue_usd": round(period_usd, 2),
            "paid_ai_cost_usd": round(paid_ai_cost, 5),
            "net_profit_usd": round(net_profit, 2),
            "margin_percent": margin_pct,
        },
        "users": {
            "total": total_users,
            "new_in_period": new_users_period,
            **plan_counts,
        },
        "pending_payments": pending_payments,
        "recent_payments": recent_payments,
    }


@router.post("/payments/{payment_id}/decision", dependencies=[Depends(_require_founder_auth)])
async def founder_payment_decision(
    payment_id: int,
    data: PaymentDecisionRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
) -> dict[str, Any]:
    res = await db.execute(select(PaymentRequest).where(PaymentRequest.id == payment_id))
    payment = res.scalar_one_or_none()
    if payment is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Payment not found.")
    if payment.status != "pending":
        return {"ok": True, "payment_id": payment.id, "status": payment.status, "already_reviewed": True}

    new_status = await apply_payment_decision(
        db, payment, action=data.action, channel_label="Aqoonle Founder App"
    )
    return {"ok": True, "payment_id": payment.id, "status": new_status, "already_reviewed": False}


@router.get("/users", dependencies=[Depends(_require_founder_auth)])
async def founder_users_list(
    db: Annotated[AsyncSession, Depends(get_db)],
    q: str = Query(default="", max_length=80),
    plan: str = Query(default="all", max_length=30),
    limit: int = Query(default=40, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
) -> dict[str, Any]:
    now = datetime.now(UTC)

    # Curriculum breakdown
    cur_res = await db.execute(
        select(User.curriculum, func.count(User.id)).group_by(User.curriculum)
    )
    curriculum_counts = {"somaliland": 0, "somalia_federal": 0, "unset": 0}
    for cur_val, cnt in cur_res.all():
        key = cur_val if cur_val in ("somaliland", "somalia_federal") else "unset"
        curriculum_counts[key] += int(cnt or 0)

    # Subquery: total USD paid per user
    paid_sq = (
        select(
            PaymentRequest.user_id.label("uid"),
            func.coalesce(func.sum(PaymentRequest.amount_usd), 0.0).label("paid_usd"),
        )
        .where(PaymentRequest.status == "approved")
        .group_by(PaymentRequest.user_id)
        .subquery()
    )
    # Subquery: logged Gemini cost per user
    ai_sq = (
        select(
            AiUsageLog.user_id.label("uid"),
            func.coalesce(func.sum(AiUsageLog.estimated_cost_usd), 0.0).label("ai_usd"),
        )
        .where(AiUsageLog.used_free_pool.is_(False))
        .group_by(AiUsageLog.user_id)
        .subquery()
    )

    stmt = (
        select(
            User,
            Subscription,
            func.coalesce(paid_sq.c.paid_usd, 0.0).label("paid_usd"),
            func.coalesce(ai_sq.c.ai_usd, 0.0).label("ai_usd"),
        )
        .outerjoin(Subscription, Subscription.user_id == User.id)
        .outerjoin(paid_sq, paid_sq.c.uid == User.id)
        .outerjoin(ai_sq, ai_sq.c.uid == User.id)
    )

    term = q.strip()
    if term:
        like_pat = f"%{term}%"
        stmt = stmt.where(
            or_(
                User.name.ilike(like_pat),
                User.phone.ilike(like_pat),
                User.email.ilike(like_pat),
            )
        )

    clean_plan = plan.strip().lower()
    if clean_plan in ("starter", "plus", "pro"):
        stmt = stmt.where(Subscription.plan == clean_plan)
    elif clean_plan == "free_trial":
        stmt = stmt.where(or_(Subscription.plan.is_(None), Subscription.plan == "free_trial"))

    stmt = stmt.order_by(desc(User.id)).offset(offset).limit(limit)
    rows = (await db.execute(stmt)).all()

    items: list[dict[str, Any]] = []
    for u, sub, paid_usd, ai_usd in rows:
        exp = _ensure_utc(sub.expires_at) if sub else None
        is_expired = bool(sub and sub.plan != "free_trial" and exp is not None and exp <= now)
        items.append(
            {
                "id": u.id,
                "name": u.name or "Student",
                "phone": u.phone or "",
                "email": u.email or "",
                "curriculum": u.curriculum or "unset",
                "state": u.state or "",
                "grade": u.grade,
                "plan": sub.plan if sub else "free_trial",
                "is_expired": is_expired,
                "expires_at": exp.isoformat() if exp else None,
                "messages_used": int(sub.messages_used) if sub else 0,
                "total_paid_usd": round(float(paid_usd or 0.0), 2),
                "ai_cost_usd": round(float(ai_usd or 0.0), 5),
                "created_at": (_ensure_utc(u.created_at) or now).isoformat(),
            }
        )

    total_matching = int((await db.execute(select(func.count(User.id)))).scalar() or 0)
    return {
        "total_users": total_matching,
        "curriculum": curriculum_counts,
        "items": items,
    }


@router.get("/system", dependencies=[Depends(_require_founder_auth)])
async def founder_system_status(
    db: Annotated[AsyncSession, Depends(get_db)],
) -> dict[str, Any]:
    settings = get_settings()
    t0 = time.monotonic()
    db_ok = True
    try:
        await db.execute(text("SELECT 1"))
    except Exception:
        db_ok = False
    db_ms = round((time.monotonic() - t0) * 1000.0, 1)

    books_total = int((await db.execute(select(func.count(Book.id)))).scalar() or 0)
    books_ready = int(
        (await db.execute(select(func.count(Book.id)).where(Book.page_count > 0))).scalar() or 0
    )
    pages_total = int((await db.execute(select(func.count(Page.id)))).scalar() or 0)
    exams_total = int((await db.execute(select(func.count(Exam.id)))).scalar() or 0)
    verified_questions = int(
        (await db.execute(select(func.count(Question.id)).where(Question.verified.is_(True)))).scalar()
        or 0
    )
    sms_total = int((await db.execute(select(func.count(SmsReceipt.id)))).scalar() or 0)
    sms_matched = int(
        (await db.execute(select(func.count(SmsReceipt.id)).where(SmsReceipt.status == "matched"))).scalar()
        or 0
    )
    last_sms_dt = (
        await db.execute(select(SmsReceipt.received_at).order_by(desc(SmsReceipt.id)).limit(1))
    ).scalar_one_or_none()

    qdrant_info: dict[str, Any] = {
        "configured": bool(settings.QDRANT_URL and settings.QDRANT_API_KEY),
        "online": False,
        "vectors_count": 0,
    }
    if settings.QDRANT_URL and settings.QDRANT_API_KEY:
        try:
            async with httpx.AsyncClient(timeout=2.5) as client:
                qr = await client.get(
                    f"{settings.QDRANT_URL.rstrip('/')}/collections/{QDRANT_COLLECTION}",
                    headers={"api-key": settings.QDRANT_API_KEY},
                )
                if qr.status_code == 200:
                    result = (qr.json() or {}).get("result") or {}
                    qdrant_info["online"] = True
                    qdrant_info["vectors_count"] = int(
                        result.get("points_count") or result.get("vectors_count") or 0
                    )
        except Exception as exc:
            logger.debug("Qdrant health check skipped: %s", exc)

    hb = get_last_sms_gateway_heartbeat()
    return {
        "app_env": settings.APP_ENV,
        "database_ok": db_ok,
        "database_latency_ms": db_ms,
        "auto_pay": {
            "enabled": settings.AUTO_PAY_ENABLED,
            "dry_run": settings.AUTO_PAY_DRY_RUN,
            "max_usd": settings.AUTO_PAY_MAX_USD,
            "window_minutes": settings.AUTO_PAY_WINDOW_MINUTES,
            "slsh_rate": settings.SLSH_RATE,
            "last_gateway_heartbeat": hb.isoformat() if hb else None,
            "sms_receipts_total": sms_total,
            "sms_receipts_matched": sms_matched,
            "last_sms_at": (_ensure_utc(last_sms_dt).isoformat() if last_sms_dt else None),
        },
        "models": {
            "chat": settings.GEMINI_CHAT_MODEL,
            "pro": settings.GEMINI_PRO_MODEL,
            "vision": settings.GEMINI_VISION_MODEL,
            "embed": settings.GEMINI_EMBED_MODEL,
            "free_trial_keys_count": len(settings.free_trial_api_keys),
            "paid_key_configured": bool(settings.GEMINI_API_KEY),
        },
        "catalog": {
            "books_total": books_total,
            "books_ready": books_ready,
            "pages_indexed": pages_total,
            "exams_total": exams_total,
            "verified_questions": verified_questions,
        },
        "qdrant": qdrant_info,
    }
