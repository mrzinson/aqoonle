from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import desc, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.auth import get_current_user
from app.db.models.ai_exam import AiExam
from app.db.models.user import User
from app.db.session import get_db
from app.schemas.ai_exam import (
    AiExamGenerateRequest,
    AiExamGradedItem,
    AiExamHistoryItem,
    AiExamQuestionOut,
    AiExamResultResponse,
    AiExamSessionResponse,
    AiExamSubmitRequest,
)
from app.services.ai_exam_service import (
    check_exam_entitlement,
    fetch_textbook_snippets,
    generate_ai_exam_questions,
    grade_ai_exam,
    utc_now,
)
from app.services.billing_service import (
    EntitlementError,
    get_or_create_subscription,
    record_chat_usage,
)

router = APIRouter(prefix="/ai-exams", tags=["AI Exam Generator"])


@router.get("/history", response_model=list[AiExamHistoryItem])
async def list_ai_exam_history(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    res = await db.execute(
        select(AiExam)
        .where(AiExam.user_id == current_user.id)
        .order_by(desc(AiExam.id))
        .limit(15)
    )
    return list(res.scalars().all())


@router.post("/generate", response_model=AiExamSessionResponse, status_code=status.HTTP_201_CREATED)
async def generate_ai_exam(
    data: AiExamGenerateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    try:
        plan, model_name = await check_exam_entitlement(db, current_user.id)
    except EntitlementError as err:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail={"code": err.code, "message": err.message},
        ) from err

    curriculum = current_user.curriculum or "somaliland"
    grade = current_user.grade or 12

    snippets, source_mode = await fetch_textbook_snippets(
        db,
        curriculum=curriculum,
        grade=grade,
        subject=data.subject,
        topic=data.topic,
    )

    try:
        questions, p_tokens, o_tokens, used_model = await generate_ai_exam_questions(
            curriculum=curriculum,
            grade=grade,
            subject=data.subject,
            topic=data.topic,
            difficulty=data.difficulty,
            question_format=data.question_format,
            question_count=data.question_count,
            language=data.language,
            model_name=model_name,
            textbook_snippets=snippets,
            source_mode=source_mode,
        )
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=f"Imtixaanka lama samayn karin hadda: {str(exc)[:140]}",
        ) from exc

    if plan == "starter":
        sub = await get_or_create_subscription(db, current_user.id)
        sub.starter_exams_used += 1
        await db.commit()

    await record_chat_usage(
        db,
        current_user.id,
        prompt_tokens=p_tokens,
        output_tokens=o_tokens,
        model_name=used_model,
        source="exam_generate",
    )

    exam = AiExam(
        user_id=current_user.id,
        curriculum=curriculum,
        grade=grade,
        subject=data.subject,
        topic=data.topic,
        difficulty=data.difficulty,
        question_format=data.question_format,
        source_mode=source_mode,
        duration_minutes=data.duration_minutes,
        question_count=len(questions),
        questions_json=questions,
        max_score=float(len(questions)),
        status="in_progress",
    )
    db.add(exam)
    await db.commit()
    await db.refresh(exam)

    return AiExamSessionResponse(
        id=exam.id,
        subject=exam.subject,
        topic=exam.topic,
        difficulty=exam.difficulty,
        question_format=exam.question_format,
        source_mode=exam.source_mode,
        duration_minutes=exam.duration_minutes,
        question_count=exam.question_count,
        questions=[
            AiExamQuestionOut(
                number=q["number"],
                type=q["type"],
                question=q["question"],
                options=q.get("options") or [],
                source_label=q.get("source_label") or "Aqoonle AI",
            )
            for q in questions
        ],
    )


@router.post("/{exam_id}/submit", response_model=AiExamResultResponse)
async def submit_ai_exam(
    exam_id: int,
    data: AiExamSubmitRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    res = await db.execute(
        select(AiExam).where(AiExam.id == exam_id, AiExam.user_id == current_user.id)
    )
    exam = res.scalar_one_or_none()
    if exam is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Exam not found.")
    if exam.status == "cancelled":
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Imtixaankan waa la joojiyay (Cancelled) lama qiimayn karo.",
        )

    if exam.status == "graded" and isinstance(exam.grading_json, list):
        return AiExamResultResponse(
            id=exam.id,
            subject=exam.subject,
            topic=exam.topic,
            difficulty=exam.difficulty,
            source_mode=exam.source_mode,
            score=exam.score,
            max_score=exam.max_score,
            percent=exam.percent,
            letter_grade=exam.letter_grade or "C",
            remark="Natiijadaada horay ayaa loo xisaabiyey.",
            status=exam.status,
            items=[AiExamGradedItem(**item) for item in exam.grading_json],
            created_at=exam.created_at,
            finished_at=exam.finished_at,
        )

    sub = await get_or_create_subscription(db, current_user.id)
    from app.core.config import get_settings

    settings = get_settings()
    model_name = settings.GEMINI_PRO_MODEL if sub.plan == "pro" else settings.GEMINI_CHAT_MODEL

    (
        graded_items,
        score,
        max_score,
        percent,
        letter_grade,
        remark,
        p_tokens,
        o_tokens,
        used_model,
    ) = await grade_ai_exam(
        questions=list(exam.questions_json or []),
        answers=data.answers,
        model_name=model_name,
    )

    if p_tokens > 0 or o_tokens > 0:
        await record_chat_usage(
            db,
            current_user.id,
            prompt_tokens=p_tokens,
            output_tokens=o_tokens,
            model_name=used_model,
            source="exam_grade",
        )

    exam.answers_json = data.answers
    exam.grading_json = graded_items
    exam.score = score
    exam.max_score = max_score
    exam.percent = percent
    exam.letter_grade = letter_grade
    exam.status = "graded"
    exam.finished_at = utc_now()
    await db.commit()
    await db.refresh(exam)

    return AiExamResultResponse(
        id=exam.id,
        subject=exam.subject,
        topic=exam.topic,
        difficulty=exam.difficulty,
        source_mode=exam.source_mode,
        score=exam.score,
        max_score=exam.max_score,
        percent=exam.percent,
        letter_grade=exam.letter_grade or letter_grade,
        remark=remark,
        status=exam.status,
        items=[AiExamGradedItem(**item) for item in graded_items],
        created_at=exam.created_at,
        finished_at=exam.finished_at,
    )


@router.post("/{exam_id}/cancel", status_code=status.HTTP_200_OK)
async def cancel_ai_exam(
    exam_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    res = await db.execute(
        select(AiExam).where(AiExam.id == exam_id, AiExam.user_id == current_user.id)
    )
    exam = res.scalar_one_or_none()
    if exam is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Exam not found.")
    if exam.status == "in_progress":
        exam.status = "cancelled"
        exam.score = 0.0
        exam.percent = 0
        exam.letter_grade = None
        exam.finished_at = utc_now()
        await db.commit()
    return {"id": exam.id, "status": exam.status}
