"""
Idempotent, resumable book ingestion pipeline for Aqoonle.

Usage (from repo root, with backend/.venv activated):
    python ingestion/ingest_books.py [--book-id 12] [--limit 10] [--skip-qdrant]

What it does for each Book in Hostinger MySQL:
1. Skips pages that are already stored in `pages` (resumable!).
2. Downloads the PDF from Cloudflare R2 via `fetch_r2_object`.
3. Extracts text per page using PyMuPDF (`fitz`).
   - If a page has < 40 characters of text (scanned/image PDF), renders it at 150 DPI
     and runs Gemini Vision OCR (`GEMINI_CHAT_MODEL`) to extract clean text + headings.
4. Upserts each page into MySQL `pages`.
5. Chunks page text (~1500 chars with 200 overlap, preserving `page_number`),
   embeds with `GEMINI_EMBED_MODEL` (`RETRIEVAL_DOCUMENT`), and upserts into
   Qdrant Cloud (`aqoonle_pages`) with metadata:
   `book_id, title, curriculum, grade, subject, page_number, chunk_id, embed_model, text`.
"""

import argparse
import asyncio
import base64
import hashlib
import os
import sys
from pathlib import Path

import httpx
from sqlalchemy import select

ROOT_DIR = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT_DIR / "backend"))

from app.core.config import get_settings  # noqa: E402
from app.db.models.book import Book, Page  # noqa: E402
from app.db.session import async_session_factory  # noqa: E402
from app.services.rag_service import QDRANT_COLLECTION, embed_text  # noqa: E402
from app.services.storage_service import fetch_r2_object  # noqa: E402

try:
    import fitz  # PyMuPDF
except ImportError:
    fitz = None


async def _ensure_qdrant_collection(dim: int) -> None:
    settings = get_settings()
    if not settings.QDRANT_URL or not settings.QDRANT_API_KEY:
        return
    base = settings.QDRANT_URL.rstrip("/")
    headers = {"api-key": settings.QDRANT_API_KEY, "Content-Type": "application/json"}
    async with httpx.AsyncClient(timeout=15.0) as client:
        r = await client.get(f"{base}/collections/{QDRANT_COLLECTION}", headers=headers)
        if r.status_code == 200:
            return
        await client.put(
            f"{base}/collections/{QDRANT_COLLECTION}",
            headers=headers,
            json={"vectors": {"size": dim, "distance": "Cosine"}},
        )
        for field_name, schema_type in [
            ("curriculum", "keyword"),
            ("grade", "integer"),
            ("subject", "keyword"),
            ("book_id", "integer"),
        ]:
            await client.put(
                f"{base}/collections/{QDRANT_COLLECTION}/index",
                headers=headers,
                json={"field_name": field_name, "field_schema": schema_type},
            )


async def _ocr_page_image(png_bytes: bytes) -> str:
    settings = get_settings()
    if not settings.GEMINI_API_KEY:
        return ""
    model = settings.GEMINI_CHAT_MODEL or "gemini-2.5-flash"
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
    b64 = base64.b64encode(png_bytes).decode("ascii")
    payload = {
        "contents": [
            {
                "role": "user",
                "parts": [
                    {"inline_data": {"mime_type": "image/png", "data": b64}},
                    {
                        "text": (
                            "Extract ALL readable text, headings, table of contents, "
                            "questions, and numbers from this textbook page cleanly. "
                            "Return ONLY the extracted text."
                        )
                    },
                ],
            }
        ],
        "generationConfig": {"temperature": 0.0, "maxOutputTokens": 2048},
    }
    try:
        async with httpx.AsyncClient(timeout=30.0) as client:
            resp = await client.post(url, params={"key": settings.GEMINI_API_KEY}, json=payload)
            if resp.status_code == 200:
                cands = resp.json().get("candidates") or []
                parts = ((cands[0].get("content") or {}).get("parts") or []) if cands else []
                return (parts[0].get("text") or "").strip() if parts else ""
    except Exception as exc:
        print(f"    OCR failed: {exc}")
    return ""


def _chunk_text(text: str, max_chars: int = 1500, overlap: int = 200) -> list[str]:
    clean = " ".join(text.split())
    if not clean:
        return []
    if len(clean) <= max_chars:
        return [clean]
    chunks: list[str] = []
    start = 0
    while start < len(clean):
        end = min(len(clean), start + max_chars)
        chunks.append(clean[start:end])
        if end == len(clean):
            break
        start = max(0, end - overlap)
    return chunks


async def ingest_books(*, book_id: int | None, limit: int | None, skip_qdrant: bool) -> None:
    if fitz is None:
        print("PyMuPDF is required: pip install pymupdf")
        return
    if async_session_factory is None:
        print("Database not configured in .env.")
        return

    settings = get_settings()
    collection_ready = False

    async with async_session_factory() as db:
        stmt = select(Book).where(Book.pdf_url.is_not(None)).order_by(Book.id)
        if book_id is not None:
            stmt = stmt.where(Book.id == book_id)
        if limit is not None:
            stmt = stmt.limit(limit)
        books = list((await db.execute(stmt)).scalars().all())
        print(f"Found {len(books)} books to process.")

        for book in books:
            if not book.pdf_url:
                continue
            existing_res = await db.execute(
                select(Page.page_number).where(Page.book_id == book.id)
            )
            existing_pages = set(existing_res.scalars().all())

            fetched = await fetch_r2_object(book.pdf_url)
            if not fetched:
                print(f"[SKIP] Book {book.id} ({book.title}): could not fetch PDF from R2.")
                continue
            pdf_bytes, _ = fetched

            doc = fitz.open(stream=pdf_bytes, filetype="pdf")
            total = len(doc)
            if book.page_count != total:
                book.page_count = total

            print(f"[BOOK {book.id}] {book.title} ({total} pages, {len(existing_pages)} already ingested)")
            qdrant_points: list[dict] = []

            for idx in range(total):
                page_num = idx + 1
                if page_num in existing_pages:
                    continue
                page = doc[idx]
                text = page.get_text("text").strip()
                if len(text) < 40:
                    pix = page.get_pixmap(dpi=140)
                    text = await _ocr_page_image(pix.tobytes("png"))

                if not text:
                    continue

                db.add(Page(book_id=book.id, page_number=page_num, text=text))

                if not skip_qdrant and settings.QDRANT_URL and settings.QDRANT_API_KEY:
                    for c_idx, chunk in enumerate(_chunk_text(text)):
                        vec = await embed_text(chunk, task_type="RETRIEVAL_DOCUMENT", timeout=10.0)
                        if not vec:
                            continue
                        if not collection_ready:
                            await _ensure_qdrant_collection(len(vec))
                            collection_ready = True
                        pid_raw = f"{book.id}:{page_num}:{c_idx}"
                        pid = int(hashlib.md5(pid_raw.encode()).hexdigest()[:15], 16)
                        qdrant_points.append(
                            {
                                "id": pid,
                                "vector": vec,
                                "payload": {
                                    "book_id": book.id,
                                    "title": book.title,
                                    "curriculum": book.curriculum,
                                    "grade": book.grade,
                                    "subject": book.subject,
                                    "page_number": page_num,
                                    "chunk_id": c_idx,
                                    "embed_model": settings.GEMINI_EMBED_MODEL,
                                    "text": chunk,
                                },
                            }
                        )

                if page_num % 10 == 0:
                    await db.commit()
                    print(f"  saved up to page {page_num}/{total}")

            await db.commit()

            if qdrant_points and settings.QDRANT_URL and settings.QDRANT_API_KEY:
                url = f"{settings.QDRANT_URL.rstrip('/')}/collections/{QDRANT_COLLECTION}/points?wait=true"
                headers = {"api-key": settings.QDRANT_API_KEY, "Content-Type": "application/json"}
                async with httpx.AsyncClient(timeout=30.0) as client:
                    for i in range(0, len(qdrant_points), 50):
                        await client.put(url, headers=headers, json={"points": qdrant_points[i : i + 50]})
                print(f"  upserted {len(qdrant_points)} Qdrant vectors for book {book.id}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Ingest Aqoonle PDFs into MySQL pages & Qdrant.")
    parser.add_argument("--book-id", type=int, default=None)
    parser.add_argument("--limit", type=int, default=None)
    parser.add_argument("--skip-qdrant", action="store_true")
    args = parser.parse_args()
    os.environ.setdefault("APP_ENV", "development")
    asyncio.run(ingest_books(book_id=args.book_id, limit=args.limit, skip_qdrant=args.skip_qdrant))


if __name__ == "__main__":
    main()
