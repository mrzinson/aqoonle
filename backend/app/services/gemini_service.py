import json
import logging
import re
from collections.abc import AsyncIterator
from pathlib import Path
from typing import Any

import httpx

from app.core.config import get_settings
from app.services.billing_service import free_trial_pool

logger = logging.getLogger(__name__)
_PROMPT_PATH = Path(__file__).resolve().parents[1] / "prompts" / "tutor.md"


class GeminiRateLimitError(RuntimeError):
    def __init__(self, retry_after_seconds: int = 15) -> None:
        self.retry_after_seconds = retry_after_seconds
        super().__init__(f"Free trial pool busy; retry in {retry_after_seconds}s.")


def load_tutor_prompt() -> str:
    if _PROMPT_PATH.exists():
        return _PROMPT_PATH.read_text(encoding="utf-8")
    return "You are Aqoonle AI, a helpful study companion for Somali students."


_SOMALI_MARKERS = {
    "waa",
    "maxay",
    "maxaa",
    "sidee",
    "sida",
    "halkee",
    "goorma",
    "igu",
    "iga",
    "iisheeg",
    "sheeg",
    "sharax",
    "sharaxaad",
    "cutubka",
    "su'aasha",
    "suaasha",
    "bogga",
    "maaha",
    "maahee",
    "sax",
    "khalad",
    "mahadsanid",
    "haye",
    "sxb",
    "waxaa",
    "waxa",
    "ayaa",
    "lagu",
    "loogu",
    "yahay",
    "tahay",
    "fadlan",
    "soo",
    "iyo",
    "hadaba",
    "haddii",
    "marka",
    "sababta",
    "xalli",
    "hubi",
    "qor",
    "buugga",
    "imtixaanka",
}


def _detect_reply_language(message: str) -> str | None:
    text = message.strip()
    if not text:
        return None
    # Strip Ask Aqoonle context header if present
    if text.startswith("[Book/Exam:") and "\n" in text:
        text = text.split("\n", 1)[1].strip()
    if not text:
        return None

    low = text.lower()
    if any(p in low for p in ("in somali", "af-soomaali", "af somali", "ku sharax soomaali")):
        return "Somali"
    if any(p in low for p in ("in english", "ku sharax english", "ingiriisi")):
        return "English"
    if any(p in low for p in ("in arabic", "بالعربية", "carabi")):
        return "Arabic"

    arabic_chars = len(re.findall(r"[\u0600-\u06FF]", text))
    latin_chars = len(re.findall(r"[A-Za-z]", text))
    if arabic_chars > latin_chars and arabic_chars >= 3:
        return "Arabic"

    words = set(re.findall(r"[a-z']+", low))
    if words & _SOMALI_MARKERS:
        return "Somali"
    if latin_chars >= 3:
        return "English"
    return None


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
    api_key_override: str | None = None,
    candidate_keys: list[str] | None = None,
    model_override: str | None = None,
    max_output_tokens: int = 2048,
    is_free_trial: bool = False,
    usage_out: dict[str, int] | None = None,
) -> AsyncIterator[str]:
    """
    Streams text chunks asynchronously from Gemini REST SSE API.
    Supports text + up to 5 inline JPEG/PNG images, key rotation for free trial,
    and usageMetadata reporting.
    """
    settings = get_settings()
    keys_to_try = list(candidate_keys or [])
    if api_key_override and api_key_override not in keys_to_try:
        keys_to_try.insert(0, api_key_override)
    if not keys_to_try and settings.GEMINI_API_KEY:
        keys_to_try = [settings.GEMINI_API_KEY]
    if not keys_to_try:
        raise RuntimeError("GEMINI_API_KEY is not configured in .env")

    model = model_override or settings.GEMINI_CHAT_MODEL or "gemini-3.5-flash-lite"
    fallback_model = settings.GEMINI_CHAT_MODEL or "gemini-3.5-flash-lite"

    contents: list[dict[str, Any]] = []
    # Keep sliding window of last 8 turns for speed and token efficiency
    for turn in history[-8:]:
        role = "model" if turn.get("role") == "assistant" else "user"
        text = (turn.get("content") or "").strip()
        if text:
            contents.append({"role": role, "parts": [{"text": text}]})

    user_parts: list[dict[str, Any]] = []
    for img_b64 in images_base64[:5]:
        cleaned = img_b64.split(",", 1)[-1].strip()
        if cleaned:
            if cleaned.startswith("iVBOR"):
                mime = "image/png"
            elif cleaned.startswith("UklGR"):
                mime = "image/webp"
            else:
                mime = "image/jpeg"
            user_parts.append(
                {
                    "inline_data": {
                        "mime_type": mime,
                        "data": cleaned,
                    }
                }
            )

    prompt_text = message.strip()
    if not prompt_text and user_parts:
        prompt_text = "Please analyze all attached images and explain clearly."
    if prompt_text:
        user_parts.append({"text": prompt_text})

    detected_lang = _detect_reply_language(message)
    effective_system = system_instruction
    if detected_lang:
        effective_system = (
            f"{system_instruction}\n\n"
            f"## MANDATORY OUTPUT LANGUAGE\n"
            f"The student's message is in **{detected_lang}**. "
            f"You MUST write your ENTIRE response (greetings, headings, explanation, and follow-up table) "
            f"100% in **{detected_lang}** ONLY. Do NOT mix in any other language unless translating a specific word."
        )

    contents.append({"role": "user", "parts": user_parts})

    has_images = bool(user_parts and any("inline_data" in p for p in user_parts))
    base_gen_config: dict[str, Any] = {
        "temperature": 0.2 if has_images else 0.7,
        "maxOutputTokens": max_output_tokens,
    }

    async with httpx.AsyncClient(timeout=httpx.Timeout(150.0, connect=15.0)) as client:
        models_to_try: list[str] = []
        for m in [model, settings.GEMINI_PRO_MODEL, fallback_model]:
            if m and m not in models_to_try:
                models_to_try.append(m)

        for model_idx, active_model in enumerate(models_to_try):
            has_next_model = model_idx < len(models_to_try) - 1
            gen_config = dict(base_gen_config)
            if "2.5" in active_model:
                gen_config["thinkingConfig"] = {
                    "thinkingBudget": 1024 if has_images else 128,
                }
            payload: dict[str, Any] = {
                "system_instruction": {"parts": [{"text": effective_system}]},
                "contents": contents,
                "generationConfig": gen_config,
            }
            url = (
                f"https://generativelanguage.googleapis.com/v1beta/models/"
                f"{active_model}:streamGenerateContent"
            )
            emitted_any = False
            try:
                for idx, active_key in enumerate(keys_to_try):
                    async with client.stream(
                        "POST",
                        url,
                        params={"alt": "sse", "key": active_key},
                        json=payload,
                    ) as response:
                        if response.status_code in (400, 404, 500, 503) and has_next_model:
                            logger.warning(
                                "Model %s returned %s; falling back to next model.",
                                active_model,
                                response.status_code,
                            )
                            break
                        if response.status_code == 429:
                            if is_free_trial:
                                free_trial_pool.mark_rate_limited(active_key, cooldown_seconds=45)
                            if idx < len(keys_to_try) - 1:
                                continue
                            if has_next_model and not is_free_trial:
                                break
                            raise GeminiRateLimitError(retry_after_seconds=15)

                        if response.status_code != 200:
                            body = await response.aread()
                            err_msg = (
                                f"Gemini API error ({response.status_code}): "
                                f"{body.decode('utf-8', errors='ignore')[:240]}"
                            )
                            if has_next_model and not emitted_any:
                                logger.warning("%s; falling back to next model.", err_msg)
                                break
                            raise RuntimeError(err_msg)

                        async for raw_line in response.aiter_lines():
                            line = raw_line.strip()
                            if not line.startswith("data:"):
                                continue
                            data_str = line[5:].strip()
                            if not data_str or data_str == "[DONE]":
                                continue
                            try:
                                chunk = json.loads(data_str)
                                meta = chunk.get("usageMetadata")
                                if isinstance(meta, dict) and usage_out is not None:
                                    usage_out["prompt_tokens"] = int(meta.get("promptTokenCount") or 0)
                                    usage_out["output_tokens"] = int(meta.get("candidatesTokenCount") or 0)
                                candidates = chunk.get("candidates") or []
                                if not candidates:
                                    continue
                                parts = (candidates[0].get("content") or {}).get("parts") or []
                                for part in parts:
                                    text = part.get("text")
                                    if text:
                                        emitted_any = True
                                        yield text
                            except (ValueError, KeyError, IndexError, TypeError):
                                continue
                        if emitted_any:
                            return
                        if has_next_model:
                            logger.warning(
                                "Model %s returned 200 with empty stream; falling back to next model.",
                                active_model,
                            )
                            break
                        raise RuntimeError(f"Model {active_model} returned an empty response.")
            except httpx.HTTPError as exc:
                if has_next_model and not emitted_any:
                    logger.warning(
                        "HTTP error on %s (%s); falling back to next model.",
                        active_model,
                        exc,
                    )
                    continue
                raise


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
