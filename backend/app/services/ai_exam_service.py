import json
import logging
from datetime import UTC, datetime
from typing import Any

import httpx
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.db.models.book import Book, Page
from app.services.billing_service import (
    EntitlementError,
    build_billing_snapshot,
    get_or_create_subscription,
)

logger = logging.getLogger(__name__)


async def check_exam_entitlement(db: AsyncSession, user_id: int) -> tuple[str, str]:
    """
    Validates whether the student can generate an AI Exam:
    - Free Trial: 0 exams (blocked)
    - Starter: max 1 exam per cycle
    - Plus & Pro: active paid balance (> 0% & not expired)
    Returns (plan_id, model_name).
    """
    settings = get_settings()
    sub = await get_or_create_subscription(db, user_id)
    snap = build_billing_snapshot(sub)

    if sub.plan == "free_trial":
        raise EntitlementError(
            code="exam_trial_locked",
            message=(
                "AI Exam Generator ma furna Free Trial-ka. "
                "Ku bilow Starter ($0.50) si aad 1 imtixaan u hesho, ama Plus ($2) / Pro ($5)!"
            ),
        )

    if not snap["is_active"]:
        raise EntitlementError(
            code="exam_plan_inactive",
            message="Qorshahaagu wuu dhacay ama wuu dhammaaday. Fadlan cusboonaysii si aad imtixaan u samayso.",
        )

    if sub.plan == "starter" and sub.starter_exams_used >= 1:
        raise EntitlementError(
            code="exam_starter_limit",
            message=(
                "Qorshaha Starter-ku wuxuu kuu oggol yahay 1 imtixaan keliya. "
                "U gudub Plus ($2) ama Pro ($5) si aad imtixaanno badan u samayso!"
            ),
        )

    if not settings.GEMINI_API_KEY:
        raise EntitlementError(
            code="server_key_missing",
            message="Adeegga AI-ga hadda cillad farsamo ayaa ku jirta. Fadlan dib iskugu day.",
        )

    model_name = settings.GEMINI_PRO_MODEL if sub.plan == "pro" else settings.GEMINI_CHAT_MODEL
    return sub.plan, model_name


async def fetch_textbook_snippets(
    db: AsyncSession,
    *,
    curriculum: str,
    grade: int,
    subject: str,
    topic: str | None,
) -> tuple[str, str]:
    """Fetches matching textbook pages from MySQL if available; otherwise falls back to AI."""
    try:
        book_stmt = select(Book).where(
            Book.curriculum == curriculum,
            Book.grade == grade,
            Book.subject.ilike(f"%{subject}%"),
        )
        book_res = await db.execute(book_stmt)
        books = list(book_res.scalars().all())
        if not books:
            return "", "ai"

        book_ids = [b.id for b in books]
        page_stmt = select(Page).where(Page.book_id.in_(book_ids))
        if topic and topic.strip():
            page_stmt = page_stmt.where(Page.text.ilike(f"%{topic.strip()}%"))
        page_stmt = page_stmt.order_by(Page.page_number).limit(4)
        page_res = await db.execute(page_stmt)
        pages = list(page_res.scalars().all())
        if not pages and topic and topic.strip():
            fallback_res = await db.execute(
                select(Page).where(Page.book_id.in_(book_ids)).order_by(Page.page_number).limit(3)
            )
            pages = list(fallback_res.scalars().all())

        if not pages:
            return "", "ai"

        book_titles = {b.id: b.title for b in books}
        snippets = [
            f"[{book_titles.get(p.book_id, subject)} - p.{p.page_number}]\n{p.text[:750]}"
            for p in pages
        ]
        return "\n\n".join(snippets), "textbook"
    except Exception as exc:
        logger.debug("Textbook snippet lookup skipped: %s", exc)
        return "", "ai"


async def _call_gemini_json(
    *,
    prompt: str,
    model_name: str,
    max_output_tokens: int = 3200,
) -> tuple[Any, int, int, str]:
    settings = get_settings()
    api_key = settings.GEMINI_API_KEY
    if not api_key:
        raise RuntimeError("GEMINI_API_KEY missing")

    fallback_model = settings.GEMINI_CHAT_MODEL or "gemini-3.5-flash-lite"
    models = [model_name] if model_name == fallback_model else [model_name, fallback_model]

    payload = {
        "contents": [{"role": "user", "parts": [{"text": prompt}]}],
        "generationConfig": {
            "temperature": 0.45,
            "maxOutputTokens": max_output_tokens,
            "responseMimeType": "application/json",
        },
    }

    async with httpx.AsyncClient(timeout=httpx.Timeout(60.0, connect=10.0)) as client:
        for active_model in models:
            url = (
                f"https://generativelanguage.googleapis.com/v1beta/models/"
                f"{active_model}:generateContent"
            )
            resp = await client.post(url, params={"key": api_key}, json=payload)
            if resp.status_code == 404 and active_model != fallback_model:
                continue
            if resp.status_code != 200:
                raise RuntimeError(f"Gemini JSON error ({resp.status_code}): {resp.text[:220]}")

            data = resp.json()
            meta = data.get("usageMetadata") or {}
            prompt_tokens = int(meta.get("promptTokenCount") or 0)
            output_tokens = int(meta.get("candidatesTokenCount") or 0)

            candidates = data.get("candidates") or []
            parts = ((candidates[0].get("content") or {}).get("parts") or []) if candidates else []
            raw_text = "".join(p.get("text") or "" for p in parts).strip()
            parsed = json.loads(raw_text)
            return parsed, prompt_tokens, output_tokens, active_model

    raise RuntimeError("All Gemini models failed for exam JSON generation.")


async def generate_ai_exam_questions(
    *,
    curriculum: str,
    grade: int,
    subject: str,
    topic: str | None,
    difficulty: str,
    question_format: str,
    question_count: int,
    language: str,
    model_name: str,
    textbook_snippets: str,
    source_mode: str,
) -> tuple[list[dict[str, Any]], int, int, str]:
    curr_label = "Somaliland" if curriculum == "somaliland" else "Somalia Federal"
    lang_note = (
        "Write all questions, options, and explanations in natural Somali (unless the subject is English)."
        if language == "so"
        else "Write clearly in English (or Somali if subject is Somali)."
    )
    format_rule = {
        "mcq": "ALL questions must be type 'mcq' with 4 distinct options.",
        "true_false": "ALL questions must be type 'true_false' with options ['Run (True)', 'Been (False)'].",
        "short_answer": "ALL questions must be type 'short_answer' with empty options [].",
        "mixed": "Mix 'mcq' (~60%), 'true_false' (~20%), and 'short_answer' (~20%).",
    }[question_format]

    source_context = (
        f"Base questions directly on these official textbook excerpts:\n{textbook_snippets}\n"
        if textbook_snippets
        else "No textbook pages provided; generate accurate national-exam-level questions for this curriculum & grade."
    )

    prompt = (
        f"You are an expert Somali curriculum exam writer for {curr_label}, Grade {grade}, Subject: {subject}.\n"
        f"Topic focus: {topic or 'General / Full Subject'}.\n"
        f"Difficulty: {difficulty}. Total questions: {question_count}.\n"
        f"{format_rule}\n"
        f"{lang_note}\n"
        f"{source_context}\n\n"
        "Return a JSON array of objects, each with exact keys:\n"
        '- "number": integer 1..N\n'
        '- "type": "mcq" | "true_false" | "short_answer"\n'
        '- "question": string\n'
        '- "options": array of strings (4 items for mcq, 2 items for true_false, [] for short_answer)\n'
        '- "correct_answer": string (must match one of options exactly for mcq/true_false, or concise model answer for short_answer)\n'
        '- "explanation": string (clear 1-2 sentence explanation)\n'
    )

    parsed, prompt_tokens, output_tokens, used_model = await _call_gemini_json(
        prompt=prompt,
        model_name=model_name,
        max_output_tokens=3600,
    )
    if not isinstance(parsed, list):
        raise RuntimeError("Gemini returned non-list exam payload.")

    source_label = "Manhajka (Book)" if source_mode == "textbook" else "Aqoonle AI"
    cleaned: list[dict[str, Any]] = []
    for idx, item in enumerate(parsed[:question_count], start=1):
        if not isinstance(item, dict):
            continue
        q_type = str(item.get("type") or "mcq")
        if q_type not in ("mcq", "true_false", "short_answer"):
            q_type = "mcq"
        options = [str(o) for o in (item.get("options") or [])]
        if q_type == "true_false" and len(options) != 2:
            options = ["Run (True)", "Been (False)"]
        if q_type == "short_answer":
            options = []
        cleaned.append(
            {
                "number": idx,
                "type": q_type,
                "question": str(item.get("question") or "").strip(),
                "options": options,
                "correct_answer": str(item.get("correct_answer") or "").strip(),
                "explanation": str(item.get("explanation") or "").strip(),
                "source_label": source_label,
            }
        )

    return cleaned, prompt_tokens, output_tokens, used_model


def compute_letter_grade(percent: int) -> tuple[str, str]:
    if percent >= 95:
        return "A+", "Heer sare! Shaqo cajiib ah ayaad qabatay."
    if percent >= 85:
        return "A", "Aad baad u dadaashay! Natiijo fiican."
    if percent >= 75:
        return "B", "Wanaagsan! Sii wad dadaalkaaga."
    if percent >= 60:
        return "C", "Waad baastay, laakiin meelaha qaar dib u eeg."
    return "F", "Ha niyad-jabin — ka shaqee su'aalihii kaa khaldamay!"


async def grade_ai_exam(
    *,
    questions: list[dict[str, Any]],
    answers: dict[str, str],
    model_name: str,
) -> tuple[list[dict[str, Any]], float, float, int, str, str, int, int, str]:
    """
    Grades MCQ and True/False locally ($0.00 cost) and batches any Short Answer
    questions into a single Gemini grading call.
    """
    short_items: list[dict[str, Any]] = []
    for q in questions:
        q_num = str(q["number"])
        if q["type"] == "short_answer":
            short_items.append(
                {
                    "number": q["number"],
                    "question": q["question"],
                    "expected_answer": q["correct_answer"],
                    "student_answer": (answers.get(q_num) or "").strip(),
                }
            )

    short_grades: dict[int, dict[str, Any]] = {}
    prompt_tokens = 0
    output_tokens = 0
    used_model = model_name

    if short_items:
        has_any_written = any(item["student_answer"] for item in short_items)
        if has_any_written:
            grade_prompt = (
                "You are a fair, encouraging Somali school teacher grading short written student answers.\n"
                "For each item, return a JSON array of objects with:\n"
                '- "number": integer\n'
                '- "score": float between 0.0 and 1.0 (0.0 wrong, 0.5 partial, 1.0 full)\n'
                '- "is_correct": boolean (true if score >= 0.75)\n'
                '- "green_pen_correction": string (concise Somali/English green-pen teacher note explaining how to write the full answer)\n\n'
                f"Items:\n{json.dumps(short_items, ensure_ascii=False)}"
            )
            try:
                parsed, prompt_tokens, output_tokens, used_model = await _call_gemini_json(
                    prompt=grade_prompt,
                    model_name=model_name,
                    max_output_tokens=1600,
                )
                if isinstance(parsed, list):
                    for g in parsed:
                        if isinstance(g, dict) and "number" in g:
                            short_grades[int(g["number"])] = g
            except Exception as exc:
                logger.warning("Short answer AI grading fallback: %s", exc)

    graded_items: list[dict[str, Any]] = []
    total_score = 0.0
    max_score = float(len(questions))

    for q in questions:
        num = int(q["number"])
        student_ans = (answers.get(str(num)) or "").strip()
        correct_ans = str(q["correct_answer"]).strip()
        explanation = str(q.get("explanation") or "")

        if q["type"] in ("mcq", "true_false"):
            is_correct = bool(student_ans) and student_ans.lower() == correct_ans.lower()
            item_score = 1.0 if is_correct else 0.0
            green_note = (
                "Sax! Jawaabtaadu waa mid sax ah."
                if is_correct
                else (
                    f"Jawaabta saxda ahi waa: {correct_ans}. "
                    f"{explanation}".strip()
                )
            )
        else:
            ai_g = short_grades.get(num)
            if ai_g:
                item_score = max(0.0, min(1.0, float(ai_g.get("score") or 0.0)))
                is_correct = bool(ai_g.get("is_correct")) or item_score >= 0.75
                green_note = str(ai_g.get("green_pen_correction") or explanation or correct_ans)
            elif not student_ans:
                item_score = 0.0
                is_correct = False
                green_note = f"Jawaab lama qorin. Jawaabta saxda ah: {correct_ans}"
            else:
                is_correct = correct_ans.lower() in student_ans.lower()
                item_score = 1.0 if is_correct else 0.0
                green_note = f"Jawaabta saxda ah: {correct_ans}. {explanation}".strip()

        total_score += item_score
        graded_items.append(
            {
                "number": num,
                "type": q["type"],
                "question": q["question"],
                "options": q.get("options") or [],
                "student_answer": student_ans,
                "correct_answer": correct_ans,
                "is_correct": is_correct,
                "score": round(item_score, 2),
                "max_score": 1.0,
                "green_pen_correction": green_note,
                "explanation": explanation,
            }
        )

    percent = round((total_score / max_score) * 100) if max_score > 0 else 0
    letter_grade, remark = compute_letter_grade(percent)
    return (
        graded_items,
        round(total_score, 2),
        max_score,
        percent,
        letter_grade,
        remark,
        prompt_tokens,
        output_tokens,
        used_model,
    )


def utc_now() -> datetime:
    return datetime.now(UTC)
