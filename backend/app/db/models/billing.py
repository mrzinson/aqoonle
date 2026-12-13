from datetime import UTC, date, datetime

from sqlalchemy import (
    BigInteger,
    Date,
    DateTime,
    Float,
    ForeignKey,
    Integer,
    String,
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
