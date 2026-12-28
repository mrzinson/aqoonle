from datetime import UTC, datetime

from sqlalchemy import (
    BigInteger,
    Boolean,
    DateTime,
    ForeignKey,
    Integer,
    String,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base


class StudyPlan(Base):
    __tablename__ = "study_plans"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    title: Mapped[str] = mapped_column(String(140), nullable=False)
    template_key: Mapped[str] = mapped_column(String(50), default="custom", nullable=False)
    goal_type: Mapped[str] = mapped_column(String(40), default="exam_prep", nullable=False)
    duration_days: Mapped[int] = mapped_column(Integer, default=30, nullable=False)
    learning_style: Mapped[str] = mapped_column(String(40), default="step_by_step", nullable=False)
    level: Mapped[str] = mapped_column(String(30), default="intermediate", nullable=False)
    calibration_days: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    start_date: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(UTC), nullable=False
    )
    end_date: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(UTC), nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(UTC), nullable=False
    )

    items = relationship(
        "StudyPlanItem",
        back_populates="plan",
        cascade="all, delete-orphan",
        lazy="selectin",
    )


class StudyPlanItem(Base):
    __tablename__ = "study_plan_items"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    plan_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey("study_plans.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    user_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    # 0=Saturday, 1=Sunday, 2=Monday, 3=Tuesday, 4=Wednesday, 5=Thursday, 6=Friday
    day_of_week: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    start_time: Mapped[str] = mapped_column(String(8), default="16:00", nullable=False)
    duration_minutes: Mapped[int] = mapped_column(Integer, default=40, nullable=False)
    subject: Mapped[str] = mapped_column(String(100), nullable=False)
    topic: Mapped[str | None] = mapped_column(String(160), nullable=True)
    book_id: Mapped[int | None] = mapped_column(BigInteger, nullable=True)
    target_page: Mapped[int | None] = mapped_column(Integer, nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(UTC), nullable=False
    )

    plan = relationship("StudyPlan", back_populates="items")


class StudySession(Base):
    __tablename__ = "study_sessions"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    plan_id: Mapped[int | None] = mapped_column(
        BigInteger,
        ForeignKey("study_plans.id", ondelete="SET NULL"),
        index=True,
        nullable=True,
    )
    item_id: Mapped[int | None] = mapped_column(
        BigInteger,
        ForeignKey("study_plan_items.id", ondelete="SET NULL"),
        nullable=True,
    )
    subject: Mapped[str] = mapped_column(String(100), nullable=False)
    scheduled_minutes: Mapped[int] = mapped_column(Integer, default=40, nullable=False)
    actual_seconds: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    # on_time | late | early_exit | missed
    attendance_status: Mapped[str] = mapped_column(
        String(24), default="on_time", index=True, nullable=False
    )
    quiz_score: Mapped[int | None] = mapped_column(Integer, nullable=True)
    mastered: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(UTC), index=True, nullable=False
    )
