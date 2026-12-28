from datetime import UTC, datetime, timedelta
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import desc, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.auth import get_current_user
from app.db.models.study_coach import StudyPlan, StudyPlanItem, StudySession
from app.db.models.user import User
from app.db.session import get_db

router = APIRouter(prefix="/study", tags=["Study Coach"])


class PlanItemIn(BaseModel):
    day_of_week: int = Field(ge=0, le=6)
    start_time: str = Field(default="16:00", max_length=8)
    duration_minutes: int = Field(default=40, ge=10, le=180)
    subject: str = Field(min_length=1, max_length=100)
    topic: str | None = Field(default=None, max_length=160)
    book_id: int | None = None
    target_page: int | None = None


class CreatePlanRequest(BaseModel):
    title: str = Field(min_length=2, max_length=140)
    template_key: str = Field(default="custom", max_length=50)
    goal_type: str = Field(default="exam_prep", max_length=40)
    duration_days: int = Field(default=30, ge=3, le=180)
    learning_style: str = Field(default="step_by_step", max_length=40)
    level: str = Field(default="intermediate", max_length=30)
    calibration_days: int = Field(default=0, ge=0, le=7)
    items: list[PlanItemIn] = Field(default_factory=list)


class LogSessionRequest(BaseModel):
    plan_id: int | None = None
    item_id: int | None = None
    subject: str = Field(min_length=1, max_length=100)
    scheduled_minutes: int = Field(default=40, ge=10, le=180)
    actual_seconds: int = Field(default=0, ge=0, le=14400)
    delay_minutes: int = Field(default=0, ge=0, le=720)
    missed: bool = False
    quiz_score: int | None = Field(default=None, ge=0, le=100)


class StudyPlanItemOut(BaseModel):
    id: int
    plan_id: int
    day_of_week: int
    start_time: str
    duration_minutes: int
    subject: str
    topic: str | None = None
    book_id: int | None = None
    target_page: int | None = None


class StudyPlanOut(BaseModel):
    id: int
    title: str
    template_key: str
    goal_type: str
    duration_days: int
    learning_style: str
    level: str
    calibration_days: int
    is_active: bool
    start_date: str
    end_date: str
    items: list[StudyPlanItemOut]


READY_TEMPLATES = [
    {
        "key": "form4_exam_prep",
        "title": "Form 4 Exam Prep",
        "duration_days": 45,
        "goal_type": "exam_prep",
        "description": "Balanced daily rotation across core national exam subjects.",
        "days": [0, 1, 2, 3, 4],
    },
    {
        "key": "weekend_revision",
        "title": "Thu & Fri Weekend Focus",
        "duration_days": 30,
        "goal_type": "revision",
        "description": "Built for students attending school Sat–Wed who revise on Thu & Fri.",
        "days": [5, 6],
    },
    {
        "key": "catch_up_14",
        "title": "Catch-Up Sprint (14 Days)",
        "duration_days": 14,
        "goal_type": "catch_up",
        "description": "Short, gentle 30-minute sessions to recover missed chapters fast.",
        "days": [0, 1, 2, 3, 4, 5],
    },
]


def _serialize_plan(plan: StudyPlan) -> StudyPlanOut:
    return StudyPlanOut(
        id=plan.id,
        title=plan.title,
        template_key=plan.template_key,
        goal_type=plan.goal_type,
        duration_days=plan.duration_days,
        learning_style=plan.learning_style,
        level=plan.level,
        calibration_days=plan.calibration_days,
        is_active=plan.is_active,
        start_date=plan.start_date.isoformat(),
        end_date=plan.end_date.isoformat(),
        items=[
            StudyPlanItemOut(
                id=i.id,
                plan_id=i.plan_id,
                day_of_week=i.day_of_week,
                start_time=i.start_time,
                duration_minutes=i.duration_minutes,
                subject=i.subject,
                topic=i.topic,
                book_id=i.book_id,
                target_page=i.target_page,
            )
            for i in plan.items
            if i.is_active
        ],
    )


def compute_attendance_status(
    *,
    missed: bool,
    delay_minutes: int,
    scheduled_minutes: int,
    actual_seconds: int,
) -> str:
    if missed:
        return "missed"
    min_required = int(scheduled_minutes * 60 * 0.8)
    if actual_seconds < min_required:
        return "early_exit"
    if delay_minutes > 10:
        return "late"
    return "on_time"


@router.get("/templates")
async def list_study_templates():
    return READY_TEMPLATES


@router.get("/plans", response_model=list[StudyPlanOut])
async def list_study_plans(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    res = await db.execute(
        select(StudyPlan)
        .where(StudyPlan.user_id == current_user.id, StudyPlan.is_active.is_(True))
        .order_by(desc(StudyPlan.created_at))
    )
    plans = res.scalars().all()
    return [_serialize_plan(p) for p in plans]


@router.post("/plans", response_model=StudyPlanOut, status_code=status.HTTP_201_CREATED)
async def create_study_plan(
    payload: CreatePlanRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    now = datetime.now(UTC)
    plan = StudyPlan(
        user_id=current_user.id,
        title=payload.title.strip(),
        template_key=payload.template_key,
        goal_type=payload.goal_type,
        duration_days=payload.duration_days,
        learning_style=payload.learning_style,
        level=payload.level,
        calibration_days=payload.calibration_days,
        is_active=True,
        start_date=now,
        end_date=now + timedelta(days=payload.duration_days),
    )
    db.add(plan)
    await db.flush()

    for it in payload.items:
        db.add(
            StudyPlanItem(
                plan_id=plan.id,
                user_id=current_user.id,
                day_of_week=it.day_of_week,
                start_time=it.start_time,
                duration_minutes=it.duration_minutes,
                subject=it.subject.strip(),
                topic=it.topic.strip() if it.topic else None,
                book_id=it.book_id,
                target_page=it.target_page,
                is_active=True,
            )
        )

    await db.commit()
    await db.refresh(plan)
    return _serialize_plan(plan)


@router.delete("/plans/{plan_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_study_plan(
    plan_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    res = await db.execute(
        select(StudyPlan).where(
            StudyPlan.id == plan_id,
            StudyPlan.user_id == current_user.id,
        )
    )
    plan = res.scalar_one_or_none()
    if plan is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Plan not found.")
    await db.delete(plan)
    await db.commit()


@router.post("/sessions", status_code=status.HTTP_201_CREATED)
async def log_study_session(
    payload: LogSessionRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    attendance = compute_attendance_status(
        missed=payload.missed,
        delay_minutes=payload.delay_minutes,
        scheduled_minutes=payload.scheduled_minutes,
        actual_seconds=payload.actual_seconds,
    )
    mastered = bool(payload.quiz_score is not None and payload.quiz_score >= 70 and not payload.missed)
    session = StudySession(
        user_id=current_user.id,
        plan_id=payload.plan_id,
        item_id=payload.item_id,
        subject=payload.subject.strip(),
        scheduled_minutes=payload.scheduled_minutes,
        actual_seconds=payload.actual_seconds,
        attendance_status=attendance,
        quiz_score=payload.quiz_score,
        mastered=mastered,
    )
    db.add(session)
    await db.commit()
    await db.refresh(session)
    return {
        "id": session.id,
        "attendance_status": attendance,
        "mastered": mastered,
        "quiz_score": session.quiz_score,
        "created_at": session.created_at.isoformat(),
    }


@router.get("/dashboard")
async def get_study_dashboard(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
    plan_id: Annotated[int | None, Query()] = None,
    range_days: Annotated[int, Query(ge=7, le=90)] = 7,
):
    since = datetime.now(UTC) - timedelta(days=range_days)
    stmt = select(StudySession).where(
        StudySession.user_id == current_user.id,
        StudySession.created_at >= since,
    )
    if plan_id is not None:
        stmt = stmt.where(StudySession.plan_id == plan_id)
    res = await db.execute(stmt.order_by(desc(StudySession.created_at)))
    sessions = res.scalars().all()

    counts = {"on_time": 0, "late": 0, "early_exit": 0, "missed": 0}
    total_seconds = 0
    scored: list[int] = []
    subject_totals: dict[str, list[int]] = {}
    daily_map: dict[str, int] = {}
    active_dates: set[str] = set()

    for s in sessions:
        key = s.attendance_status if s.attendance_status in counts else "on_time"
        counts[key] += 1
        total_seconds += s.actual_seconds
        day_key = s.created_at.date().isoformat()
        daily_map[day_key] = daily_map.get(day_key, 0) + (s.actual_seconds // 60)
        if s.attendance_status != "missed":
            active_dates.add(day_key)
        if s.quiz_score is not None:
            scored.append(s.quiz_score)
            subject_totals.setdefault(s.subject, []).append(s.quiz_score)

    total_sessions = len(sessions)
    on_time_percent = (
        round((counts["on_time"] / total_sessions) * 100) if total_sessions else 0
    )
    avg_quiz = round(sum(scored) / len(scored)) if scored else 0
    readiness_percent = round(avg_quiz * 0.65 + on_time_percent * 0.35) if total_sessions else 0

    streak_days = 0
    today = datetime.now(UTC).date()
    for offset in range(range_days):
        d = (today - timedelta(days=offset)).isoformat()
        if d in active_dates:
            streak_days += 1
        elif offset > 0:
            break

    daily_series = []
    for offset in range(range_days - 1, -1, -1):
        d = (today - timedelta(days=offset)).isoformat()
        daily_series.append({"date": d, "minutes": daily_map.get(d, 0)})

    subject_mastery = [
        {"subject": subj, "score": round(sum(vals) / len(vals)), "sessions": len(vals)}
        for subj, vals in sorted(subject_totals.items())
    ]

    return {
        "range_days": range_days,
        "plan_id": plan_id,
        "total_minutes": total_seconds // 60,
        "streak_days": streak_days,
        "on_time_percent": on_time_percent,
        "avg_quiz_score": avg_quiz,
        "readiness_percent": readiness_percent,
        "counts": counts,
        "daily_minutes": daily_series,
        "subject_mastery": subject_mastery,
    }
