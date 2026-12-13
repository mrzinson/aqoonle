from datetime import UTC, datetime
from typing import Any

from sqlalchemy import (
    JSON,
    BigInteger,
    DateTime,
    Float,
    ForeignKey,
    Integer,
    String,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base


class AiExam(Base):
    __tablename__ = "ai_exams"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    curriculum: Mapped[str] = mapped_column(String(50), default="somaliland", nullable=False)
    grade: Mapped[int] = mapped_column(Integer, default=12, nullable=False)
    subject: Mapped[str] = mapped_column(String(100), nullable=False)
    topic: Mapped[str | None] = mapped_column(String(200), nullable=True)
    difficulty: Mapped[str] = mapped_column(String(30), default="medium", nullable=False)
    question_format: Mapped[str] = mapped_column(String(30), default="mixed", nullable=False)
    source_mode: Mapped[str] = mapped_column(String(30), default="ai", nullable=False)  # textbook, ai, mixed
    duration_minutes: Mapped[int] = mapped_column(Integer, default=10, nullable=False)
    question_count: Mapped[int] = mapped_column(Integer, default=10, nullable=False)

    questions_json: Mapped[Any] = mapped_column(JSON, nullable=False)
    answers_json: Mapped[Any | None] = mapped_column(JSON, nullable=True)
    grading_json: Mapped[Any | None] = mapped_column(JSON, nullable=True)

    score: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    max_score: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    percent: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    letter_grade: Mapped[str | None] = mapped_column(String(8), nullable=True)
    status: Mapped[str] = mapped_column(String(20), default="in_progress", index=True, nullable=False)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(UTC), nullable=False
    )
    finished_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    user = relationship("User")
