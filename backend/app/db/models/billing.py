from datetime import UTC, date, datetime

from sqlalchemy import (
    BigInteger,
    Boolean,
    Date,
    DateTime,
    Float,
    ForeignKey,
    Integer,
    String,
    Text,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base


class Subscription(Base):
    __tablename__ = "subscriptions"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey("users.id", ondelete="CASCADE"),
        unique=True,
        index=True,
        nullable=False,
    )
    plan: Mapped[str] = mapped_column(String(30), default="free_trial", nullable=False)
    plan_price_usd: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    # Internal 10% AI cost cap (never exposed to clients)
    internal_budget_usd: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    internal_spent_usd: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    messages_used: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    starter_exams_used: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    trial_messages_today: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    trial_last_reset_date: Mapped[date | None] = mapped_column(Date, nullable=True)

    started_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(UTC), nullable=False
    )
    expires_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(UTC),
        onupdate=lambda: datetime.now(UTC),
        nullable=False,
    )

    user = relationship("User", back_populates="subscription")


class PaymentRequest(Base):
    __tablename__ = "payment_requests"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    plan: Mapped[str] = mapped_column(String(30), nullable=False)  # starter, plus, pro
    provider: Mapped[str] = mapped_column(String(30), nullable=False)  # zaad, edahab, evc_plus
    currency: Mapped[str] = mapped_column(String(10), nullable=False)  # USD, SLSH
    amount_usd: Mapped[float] = mapped_column(Float, nullable=False)
    amount_local: Mapped[float] = mapped_column(Float, nullable=False)
    sender_phone: Mapped[str] = mapped_column(String(30), nullable=False)
    receiver_phone: Mapped[str] = mapped_column(String(30), nullable=False)
    ussd_code: Mapped[str] = mapped_column(String(80), nullable=False)
    status: Mapped[str] = mapped_column(String(20), default="pending", index=True, nullable=False)
    telegram_message_id: Mapped[int | None] = mapped_column(BigInteger, nullable=True)
    admin_note: Mapped[str | None] = mapped_column(String(255), nullable=True)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(UTC), nullable=False
    )
    reviewed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    user = relationship("User", back_populates="payment_requests")


class SmsReceipt(Base):
    """Persisted incoming mobile-money SMS receipt for replay-safe auto-verification."""

    __tablename__ = "sms_receipts"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    tx_ref: Mapped[str | None] = mapped_column(String(64), unique=True, index=True, nullable=True)
    sms_hash: Mapped[str] = mapped_column(String(64), unique=True, index=True, nullable=False)
    provider: Mapped[str] = mapped_column(String(30), index=True, nullable=False)  # zaad, edahab, evc_plus
    currency: Mapped[str] = mapped_column(String(10), nullable=False)  # USD, SLSH
    amount: Mapped[float] = mapped_column(Float, nullable=False)
    sender_phone_last9: Mapped[str] = mapped_column(String(12), index=True, nullable=False)
    sender_name: Mapped[str | None] = mapped_column(String(140), nullable=True)
    sender_header: Mapped[str] = mapped_column(String(64), nullable=False)
    raw_text: Mapped[str] = mapped_column(Text, nullable=False)
    received_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(UTC), nullable=False
    )
    status: Mapped[str] = mapped_column(
        String(20), default="unmatched", index=True, nullable=False
    )  # unmatched, matched, dry_run, ignored
    matched_payment_id: Mapped[int | None] = mapped_column(
        BigInteger,
        ForeignKey("payment_requests.id", ondelete="SET NULL"),
        index=True,
        nullable=True,
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(UTC), nullable=False
    )


class AiUsageLog(Base):
    """Immutable per-request ledger of Gemini API tokens and estimated USD cost."""

    __tablename__ = "ai_usage_logs"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[int | None] = mapped_column(
        BigInteger,
        ForeignKey("users.id", ondelete="SET NULL"),
        index=True,
        nullable=True,
    )
    source: Mapped[str] = mapped_column(String(30), default="chat", index=True, nullable=False)
    model_name: Mapped[str] = mapped_column(String(80), index=True, nullable=False)
    prompt_tokens: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    output_tokens: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    estimated_cost_usd: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    used_free_pool: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(UTC), index=True, nullable=False
    )
