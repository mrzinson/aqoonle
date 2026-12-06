import json
from collections.abc import AsyncIterator
from pathlib import Path
from typing import Any

import httpx

from app.core.config import get_settings

_PROMPT_PATH = Path(__file__).resolve().parents[1] / "prompts" / "tutor.md"


def load_tutor_prompt() -> str:
    if _PROMPT_PATH.exists():
        return _PROMPT_PATH.read_text(encoding="utf-8")
    return "You are Aqoonle AI, a helpful study companion for Somali students."


def build_system_instruction(
    *,
    curriculum: str,
    grade: int,
    subject: str,
    textbooks_only: bool,
    student_name: str | None = None,
) -> str:
    base = load_tutor_prompt()
    curriculum_label = "Somaliland" if curriculum == "somaliland" else "Somalia Federal"
    mode_note = (
        "ON (stay strictly within official curriculum textbook scope)"
        if textbooks_only
        else "OFF (curriculum + general knowledge & friendly conversation)"
    )
    return (
        f"{base}\n\n"
        f"## Current Student Context\n"
        f"- Student Name: {student_name or 'Student'}\n"
        f"- Curriculum: {curriculum_label}\n"
        f"- Grade / Class: Grade {grade}\n"
        f"- Active Subject Filter: {subject}\n"
        f"- Textbooks Only Mode: {mode_note}\n"
    )


async def stream_gemini_chat(
    *,
    message: str,
    history: list[dict[str, str]],
    images_base64: list[str],
    system_instruction: str,
) -> AsyncIterator[str]:
    """
    Streams text chunks asynchronously from Gemini REST SSE API.
    Supports text + up to 5 inline JPEG/PNG images.
    """
    settings = get_settings()
    api_key = settings.GEMINI_API_KEY
    if not api_key:
        raise RuntimeError("GEMINI_API_KEY is not configured in .env")

    model = settings.GEMINI_CHAT_MODEL or "gemini-2.5-flash"
    url = (
        f"https://generativelanguage.googleapis.com/v1beta/models/"
        f"{model}:streamGenerateContent"
    )

    contents: list[dict[str, Any]] = []
    # Keep sliding window of last 12 turns for speed and token efficiency
    for turn in history[-12:]:
        role = "model" if turn.get("role") == "assistant" else "user"
        text = (turn.get("content") or "").strip()
        if text:
            contents.append({"role": role, "parts": [{"text": text}]})

    user_parts: list[dict[str, Any]] = []
    for img_b64 in images_base64[:5]:
        cleaned = img_b64.split(",", 1)[-1].strip()
        if cleaned:
            user_parts.append(
                {
                    "inline_data": {
                        "mime_type": "image/jpeg",
                        "data": cleaned,
                    }
                }
            )

    prompt_text = message.strip()
    if not prompt_text and user_parts:
        prompt_text = "Please analyze all attached images and explain clearly."
    if prompt_text:
        user_parts.append({"text": prompt_text})

    contents.append({"role": "user", "parts": user_parts})

    payload: dict[str, Any] = {
        "system_instruction": {"parts": [{"text": system_instruction}]},
        "contents": contents,
        "generationConfig": {
            "temperature": 0.7,
            "maxOutputTokens": 2048,
        },
    }

    async with httpx.AsyncClient(timeout=httpx.Timeout(60.0, connect=10.0)) as client:
        async with client.stream(
            "POST",
            url,
            params={"alt": "sse", "key": api_key},
            json=payload,
        ) as response:
            if response.status_code != 200:
                body = await response.aread()
                raise RuntimeError(
                    f"Gemini API error ({response.status_code}): {body.decode('utf-8', errors='ignore')[:240]}"
                )

            async for raw_line in response.aiter_lines():
                line = raw_line.strip()
                if not line.startswith("data:"):
                    continue
                data_str = line[5:].strip()
                if not data_str or data_str == "[DONE]":
                    continue
                try:
                    chunk = json.loads(data_str)
                    candidates = chunk.get("candidates") or []
                    if not candidates:
                        continue
                    parts = (candidates[0].get("content") or {}).get("parts") or []
                    for part in parts:
                        text = part.get("text")
                        if text:
                            yield text
                except (ValueError, KeyError, IndexError, TypeError):
                    continue


async def generate_thread_title(user_message: str, ai_reply: str) -> str:
    """Generates a concise 3-6 word chat title from the first exchange."""
    fallback = (user_message or ai_reply or "New Study Chat").strip().splitlines()[0][:52]
    settings = get_settings()
    api_key = settings.GEMINI_API_KEY
    model = settings.GEMINI_CHAT_MODEL
    if not api_key or not model:
        return fallback

    prompt = (
        "Create a short, clean 3 to 6 word title for this student chat exchange. "
        "Match the language of the student's message (Somali or English). "
        "Return ONLY the title text — no quotes, no punctuation at the end, no markdown.\n\n"
        f"Student: {user_message.strip()[:280]}\n"
        f"Tutor: {ai_reply.strip()[:280]}"
    )
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
    payload = {
        "contents": [{"role": "user", "parts": [{"text": prompt}]}],
        "generationConfig": {"temperature": 0.3, "maxOutputTokens": 24},
    }
    try:
        async with httpx.AsyncClient(timeout=httpx.Timeout(4.0, connect=2.0)) as client:
            resp = await client.post(url, params={"key": api_key}, json=payload)
            if resp.status_code == 200:
                data = resp.json()
                candidates = data.get("candidates") or []
                parts = ((candidates[0].get("content") or {}).get("parts") or []) if candidates else []
                title = (parts[0].get("text") or "").strip().strip('"').strip("'").rstrip(".")
                if title:
                    return title[:64]
    except Exception:
        pass
    return fallback
