import logging
import re
from dataclasses import dataclass
from typing import Any

import httpx
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.db.models.book import Book, Page

logger = logging.getLogger(__name__)

QDRANT_COLLECTION = "aqoonle_pages"

_STOPWORDS = {
    "the",
    "and",
    "for",
    "with",
    "what",
    "which",
    "where",
    "when",
    "how",
    "who",
    "this",
    "that",
    "from",
    "about",
    "into",
    "your",
    "you",
    "waxa",
    "waxaa",
    "waa",
    "iyo",
    "ama",
    "aan",
    "kuu",
    "igu",
    "iga",
    "iisheeg",
    "sheeg",
    "magaciisa",
    "maxaa",
    "maxay",
    "sidee",
    "sida",
    "halkee",
    "goorma",
    "inta",
    "ka",
    "ku",
    "la",
    "oo",
    "ee",
    "si",
    "in",
    "uu",
    "ay",
    "ayaa",
    "leh",
    "yahay",
    "tahay",
}


@dataclass
class RagResult:
    context_block: str
    sources: list[dict[str, Any]]


async def embed_text(
    text: str,
    *,
    task_type: str = "RETRIEVAL_QUERY",
    timeout: float = 1.5,
) -> list[float] | None:
    settings = get_settings()
    if not settings.GEMINI_API_KEY or not settings.GEMINI_EMBED_MODEL:
        return None
    url = (
        f"https://generativelanguage.googleapis.com/v1beta/models/"
        f"{settings.GEMINI_EMBED_MODEL}:embedContent"
    )
    payload = {
        "model": f"models/{settings.GEMINI_EMBED_MODEL}",
        "content": {"parts": [{"text": text[:1500]}]},
        "taskType": task_type,
    }
    try:
        async with httpx.AsyncClient(timeout=timeout) as client:
            resp = await client.post(url, params={"key": settings.GEMINI_API_KEY}, json=payload)
            if resp.status_code == 200:
                values = (resp.json().get("embedding") or {}).get("values")
                if isinstance(values, list) and values:
                    return values
    except Exception as exc:
        logger.debug("Gemini embed failed: %s", exc)
    return None


async def _search_qdrant(
    *,
    vector: list[float],
    curriculum: str,
    grade: int,
    subject: str | None,
    limit: int = 4,
) -> list[dict[str, Any]]:
    settings = get_settings()
    if not settings.QDRANT_URL or not settings.QDRANT_API_KEY:
        return []

    must_filters: list[dict[str, Any]] = [
        {"key": "curriculum", "match": {"value": curriculum}},
        {"key": "grade", "match": {"value": grade}},
    ]
    if subject and subject.strip() and subject.strip().lower() != "all":
        must_filters.append({"key": "subject", "match": {"value": subject.strip()}})

    url = f"{settings.QDRANT_URL.rstrip('/')}/collections/{QDRANT_COLLECTION}/points/search"
    headers = {"api-key": settings.QDRANT_API_KEY, "Content-Type": "application/json"}
    body = {
        "vector": vector,
        "filter": {"must": must_filters},
        "limit": limit,
        "with_payload": True,
        "score_threshold": 0.42,
    }
    try:
        async with httpx.AsyncClient(timeout=1.4) as client:
            resp = await client.post(url, headers=headers, json=body)
            if resp.status_code == 200:
                return resp.json().get("result") or []
    except Exception as exc:
        logger.debug("Qdrant search failed: %s", exc)
    return []


def _extract_keywords(query: str) -> list[str]:
    words = re.findall(r"[A-Za-z0-9\u0600-\u06FF]{2,}", query.lower())
    out: list[str] = []
    for w in words:
        if w in _STOPWORDS:
            continue
        if w not in out:
            out.append(w)
    return out[:6]


async def retrieve_book_context(
    db: AsyncSession,
    *,
    query: str,
    curriculum: str,
    grade: int,
    subject: str | None,
) -> RagResult:
    """Fast curriculum-filtered retrieval (Qdrant vector + MySQL page fallback)."""
    books_stmt = select(Book).where(Book.curriculum == curriculum, Book.grade == grade)
    if subject and subject.strip() and subject.strip().lower() != "all":
        books_stmt = books_stmt.where(Book.subject == subject.strip())
    books_res = await db.execute(books_stmt)
    books = list(books_res.scalars().all())
    if not books:
        # Fallback: include all grades in same curriculum if student mentioned another form/grade
        all_res = await db.execute(select(Book).where(Book.curriculum == curriculum).limit(40))
        books = list(all_res.scalars().all())

    if not books:
        return RagResult(context_block="", sources=[])

    book_titles_line = ", ".join(f"{b.title} ({b.subject}, Grade {b.grade})" for b in books[:15])
    chunks_text: list[str] = []
    sources: list[dict[str, Any]] = []
    seen_pages: set[tuple[int, int]] = set()

    # 1. Try Qdrant vector search first
    vector = await embed_text(query, task_type="RETRIEVAL_QUERY", timeout=1.3)
    if vector is not None:
        hits = await _search_qdrant(
            vector=vector,
            curriculum=curriculum,
            grade=grade,
            subject=subject,
            limit=4,
        )
        for hit in hits:
            payload = hit.get("payload") or {}
            bid = int(payload.get("book_id") or 0)
            pnum = int(payload.get("page_number") or 0)
            title = str(payload.get("title") or "")
            subj = str(payload.get("subject") or "")
            txt = str(payload.get("text") or "").strip()
            if bid and pnum and txt:
                if (bid, pnum) not in seen_pages:
                    seen_pages.add((bid, pnum))
                    sources.append(
                        {
                            "book_id": bid,
                            "book_title": title,
                            "page_number": pnum,
                            "subject": subj,
                        }
                    )
                chunks_text.append(f"[{title} · Page {pnum}]\n{txt[:1200]}")

    # 2. Fast MySQL keyword/TOC fallback when Qdrant has < 2 hits
    if len(chunks_text) < 2:
        keywords = _extract_keywords(query)
        book_ids = [b.id for b in books]
        book_map = {b.id: b for b in books}
        q_lower = query.lower()
        wants_toc = any(
            k in q_lower
            for k in ("chapter", "cutub", "contents", "fihrist", "unwaan", "cinwaan", "qayb")
        )
        page_stmt = select(Page).where(Page.book_id.in_(book_ids))
        if wants_toc:
            page_stmt = page_stmt.where(Page.page_number <= 12)
        elif keywords:
            page_stmt = page_stmt.where(Page.text.ilike(f"%{keywords[0]}%"))
        page_stmt = page_stmt.limit(8)
        page_res = await db.execute(page_stmt)
        for p in page_res.scalars().all():
            if (p.book_id, p.page_number) in seen_pages:
                continue
            b = book_map.get(p.book_id)
            if not b:
                continue
            seen_pages.add((p.book_id, p.page_number))
            sources.append(
                {
                    "book_id": b.id,
                    "book_title": b.title,
                    "page_number": p.page_number,
                    "subject": b.subject,
                }
            )
            chunks_text.append(f"[{b.title} · Page {p.page_number}]\n{p.text[:1200]}")
            if len(chunks_text) >= 4:
                break

    lines = [f"Available curriculum books for this student: {book_titles_line}"]
    if chunks_text:
        lines.append("Official Textbook Excerpts (use these exact facts, chapters & page numbers):")
        lines.extend(chunks_text)

    return RagResult(
        context_block="\n\n".join(lines),
        sources=sources[:4],
    )
