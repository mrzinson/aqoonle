import asyncio
import json
import time
from typing import Annotated

from fastapi import APIRouter, Depends, Header, HTTPException, Query, Request, Response, status
from fastapi.responses import RedirectResponse
from pydantic import BaseModel
from sqlalchemy import asc, desc, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.db.models.book import Book
from app.db.models.exam import Exam
from app.db.session import get_db
from app.services.storage_service import (
    fetch_r2_object,
    generate_presigned_r2_url,
    proxy_r2_pdf_response,
)

router = APIRouter(tags=["Library & Past Exams"])


def format_grade_label(grade: int) -> str:
    if grade <= 8:
        return f"Class {grade}"
    return f"Form {grade - 8}"


class BookSummaryResponse(BaseModel):
    id: int
    title: str
    curriculum: str
    state: str | None = None
    grade: int
    grade_label: str
    subject: str
    language: str
    has_cover: bool
    has_pdf: bool
    page_count: int
    pages_mode: str = "pdf"


class ExamSummaryResponse(BaseModel):
    id: int
    title: str
    curriculum: str
    state: str | None = None
    year: int
    grade: int
    grade_label: str
    subject: str
    has_cover: bool
    has_pdf: bool
    duration_minutes: int
    page_count: int = 0
    pages_mode: str = "pdf"


async def _get_webp_manifest_map(prefix: str, ids: list[int]) -> dict[int, int | None]:
    if not ids:
        return {}
    sem = asyncio.Semaphore(16)

    async def _one(item_id: int) -> tuple[int, int | None]:
        async with sem:
            return item_id, await _get_webp_manifest_pages(prefix, item_id)

    results = await asyncio.gather(*[_one(i) for i in ids], return_exceptions=True)
    out: dict[int, int | None] = {}
    for res in results:
        if isinstance(res, tuple):
            out[res[0]] = res[1]
    return out


@router.get("/books", response_model=list[BookSummaryResponse])
async def list_books(
    db: Annotated[AsyncSession, Depends(get_db)],
    curriculum: Annotated[str | None, Query()] = None,
    grade: Annotated[int | None, Query(ge=7, le=12)] = None,
    subject: Annotated[str | None, Query()] = None,
    q: Annotated[str | None, Query()] = None,
):
    stmt = select(Book).where(Book.grade >= 7)
    if curriculum and curriculum.strip():
        stmt = stmt.where(Book.curriculum == curriculum.strip())
    if grade is not None:
        stmt = stmt.where(Book.grade == grade)
    if subject and subject.strip() and subject.strip().lower() != "all":
        stmt = stmt.where(Book.subject == subject.strip())
    if q and q.strip():
        like = f"%{q.strip()}%"
        stmt = stmt.where(Book.title.ilike(like) | Book.subject.ilike(like))
    stmt = stmt.order_by(asc(Book.grade), asc(Book.subject), asc(Book.title))

    res = await db.execute(stmt)
    rows = list(res.scalars().all())
    manifests = await _get_webp_manifest_map("book_pages", [b.id for b in rows if b.pdf_url])
    return [
        BookSummaryResponse(
            id=b.id,
            title=b.title,
            curriculum=b.curriculum,
            state=b.state,
            grade=b.grade,
            grade_label=format_grade_label(b.grade),
            subject=b.subject,
            language=b.language,
            has_cover=bool(b.cover_url),
            has_pdf=bool(b.pdf_url),
            page_count=manifests.get(b.id) or b.page_count,
            pages_mode="webp" if manifests.get(b.id) else "pdf",
        )
        for b in rows
    ]


async def _serve_media(
    raw_key: str | None,
    *,
    default_ct: str,
    not_found_msg: str,
    range_header: str | None = None,
) -> Response:
    if not raw_key:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=not_found_msg)
    fetched = await fetch_r2_object(raw_key)
    if fetched is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Faylkan hadda diyaar ma aha. Fadlan dib u tijaabi.",
        )
    content, content_type = fetched
    total_len = len(content)
    media_type = content_type or default_ct
    base_headers = {
        "Accept-Ranges": "bytes",
        "Cache-Control": "public, max-age=604800",
    }

    if range_header and range_header.lower().startswith("bytes="):
        spec = range_header[6:].split(",")[0].strip()
        start_str, _, end_str = spec.partition("-")
        try:
            if start_str == "":
                suffix_len = int(end_str)
                start = max(0, total_len - suffix_len)
                end = total_len - 1
            else:
                start = int(start_str)
                end = int(end_str) if end_str else total_len - 1
                end = min(end, total_len - 1)
            if 0 <= start <= end < total_len:
                return Response(
                    content=content[start : end + 1],
                    status_code=status.HTTP_206_PARTIAL_CONTENT,
                    media_type=media_type,
                    headers={
                        **base_headers,
                        "Content-Range": f"bytes {start}-{end}/{total_len}",
                        "Content-Length": str(end - start + 1),
                    },
                )
        except ValueError:
            pass

    return Response(
        content=content,
        media_type=media_type,
        headers={
            **base_headers,
            "Content-Length": str(total_len),
        },
    )


@router.get("/books/{book_id}/cover")
async def get_book_cover(book_id: int, db: Annotated[AsyncSession, Depends(get_db)]):
    res = await db.execute(select(Book).where(Book.id == book_id))
    book = res.scalar_one_or_none()
    if not book:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Book not found.")
    return await _serve_media(book.cover_url, default_ct="image/jpeg", not_found_msg="Cover not found.")


@router.api_route("/books/{book_id}/pdf", methods=["GET", "HEAD"])
async def get_book_pdf(
    book_id: int,
    request: Request,
    db: Annotated[AsyncSession, Depends(get_db)],
    range_hdr: Annotated[str | None, Header(alias="Range")] = None,
    origin: Annotated[str | None, Header(alias="Origin")] = None,
):
    res = await db.execute(select(Book).where(Book.id == book_id))
    book = res.scalar_one_or_none()
    if not book:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Book not found.")
    if not book.pdf_url:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="PDF not found.")
    # Browsers enforce CORS across redirects to R2; proxy Range chunks on Web requests
    if origin or request.method == "HEAD":
        return await proxy_r2_pdf_response(
            book.pdf_url,
            method=request.method,
            range_header=range_hdr,
        )
    direct = generate_presigned_r2_url(book.pdf_url, expires_in=3600)
    if direct:
        return RedirectResponse(url=direct, status_code=status.HTTP_307_TEMPORARY_REDIRECT)
    return await _serve_media(
        book.pdf_url,
        default_ct="application/pdf",
        not_found_msg="PDF not found.",
        range_header=range_hdr,
    )


class PagesManifestResponse(BaseModel):
    mode: str  # "webp" | "pdf"
    total_pages: int


_MANIFEST_CACHE: dict[str, tuple[float, int | None]] = {}
_MANIFEST_TTL_SECONDS = 300.0


async def _get_webp_manifest_pages(prefix: str, item_id: int) -> int | None:
    key = f"{prefix}/{item_id}/manifest.json"
    now = time.monotonic()
    cached = _MANIFEST_CACHE.get(key)
    if cached is not None and (now - cached[0]) < _MANIFEST_TTL_SECONDS:
        return cached[1]

    fetched = await fetch_r2_object(key)
    total: int | None = None
    if fetched is not None:
        try:
            data = json.loads(fetched[0].decode("utf-8"))
            n = int(data.get("total_pages", 0))
            if n > 0:
                total = n
        except Exception:
            total = None
    _MANIFEST_CACHE[key] = (now, total)
    return total


async def _serve_fast_page_image(
    *,
    prefix: str,
    item_id: int,
    page_number: int,
    request: Request,
    origin: str | None,
):
    if page_number < 1 or page_number > 2000:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Page not found.")
    key = f"{prefix}/{item_id}/page_{page_number:04d}.webp"
    if origin or request.method == "HEAD":
        return await proxy_r2_pdf_response(
            key,
            method=request.method,
            default_content_type="image/webp",
        )
    direct = generate_presigned_r2_url(key, expires_in=3600)
    if direct:
        return RedirectResponse(url=direct, status_code=status.HTTP_307_TEMPORARY_REDIRECT)
    return await _serve_media(key, default_ct="image/webp", not_found_msg="Page image not found.")


@router.get("/books/{book_id}/pages-manifest", response_model=PagesManifestResponse)
async def get_book_pages_manifest(book_id: int, db: Annotated[AsyncSession, Depends(get_db)]):
    res = await db.execute(select(Book).where(Book.id == book_id))
    book = res.scalar_one_or_none()
    if not book:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Book not found.")
    total_webp = await _get_webp_manifest_pages("book_pages", book_id)
    if total_webp:
        return PagesManifestResponse(mode="webp", total_pages=total_webp)
    return PagesManifestResponse(mode="pdf", total_pages=book.page_count or 0)


@router.api_route("/books/{book_id}/pages/{page_number}/image", methods=["GET", "HEAD"])
async def get_book_page_image(
    book_id: int,
    page_number: int,
    request: Request,
    origin: Annotated[str | None, Header(alias="Origin")] = None,
):
    return await _serve_fast_page_image(
        prefix="book_pages",
        item_id=book_id,
        page_number=page_number,
        request=request,
        origin=origin,
    )


@router.get("/exams/{exam_id}/pages-manifest", response_model=PagesManifestResponse)
async def get_exam_pages_manifest(exam_id: int, db: Annotated[AsyncSession, Depends(get_db)]):
    res = await db.execute(select(Exam).where(Exam.id == exam_id))
    exam = res.scalar_one_or_none()
    if not exam:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Exam not found.")
    total_webp = await _get_webp_manifest_pages("exam_pages", exam_id)
    if total_webp:
        return PagesManifestResponse(mode="webp", total_pages=total_webp)
    return PagesManifestResponse(mode="pdf", total_pages=0)


@router.api_route("/exams/{exam_id}/pages/{page_number}/image", methods=["GET", "HEAD"])
async def get_exam_page_image(
    exam_id: int,
    page_number: int,
    request: Request,
    origin: Annotated[str | None, Header(alias="Origin")] = None,
):
    return await _serve_fast_page_image(
        prefix="exam_pages",
        item_id=exam_id,
        page_number=page_number,
        request=request,
        origin=origin,
    )


@router.get("/exams", response_model=list[ExamSummaryResponse])
async def list_exams(
    db: Annotated[AsyncSession, Depends(get_db)],
    curriculum: Annotated[str | None, Query()] = None,
    year: Annotated[int | None, Query()] = None,
    grade: Annotated[int | None, Query(ge=7, le=12)] = None,
    subject: Annotated[str | None, Query()] = None,
):
    stmt = select(Exam).where(Exam.grade >= 7)
    if curriculum and curriculum.strip():
        stmt = stmt.where(Exam.curriculum == curriculum.strip())
    if year is not None:
        stmt = stmt.where(Exam.year == year)
    if grade is not None:
        stmt = stmt.where(Exam.grade == grade)
    if subject and subject.strip() and subject.strip().lower() != "all":
        stmt = stmt.where(Exam.subject == subject.strip())
    stmt = stmt.order_by(desc(Exam.year), asc(Exam.subject), asc(Exam.title))

    res = await db.execute(stmt)
    rows = list(res.scalars().all())
    manifests = await _get_webp_manifest_map("exam_pages", [e.id for e in rows if e.pdf_url])
    return [
        ExamSummaryResponse(
            id=e.id,
            title=e.title,
            curriculum=e.curriculum,
            state=e.state,
            year=e.year,
            grade=e.grade,
            grade_label=format_grade_label(e.grade),
            subject=e.subject,
            has_cover=bool(e.cover_url),
            has_pdf=bool(e.pdf_url),
            duration_minutes=e.duration_minutes,
            page_count=manifests.get(e.id) or 0,
            pages_mode="webp" if manifests.get(e.id) else "pdf",
        )
        for e in rows
    ]


@router.get("/exams/{exam_id}/cover")
async def get_exam_cover(exam_id: int, db: Annotated[AsyncSession, Depends(get_db)]):
    res = await db.execute(select(Exam).where(Exam.id == exam_id))
    exam = res.scalar_one_or_none()
    if not exam:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Exam not found.")
    return await _serve_media(exam.cover_url, default_ct="image/jpeg", not_found_msg="Cover not found.")


@router.api_route("/exams/{exam_id}/pdf", methods=["GET", "HEAD"])
async def get_exam_pdf(
    exam_id: int,
    request: Request,
    db: Annotated[AsyncSession, Depends(get_db)],
    range_hdr: Annotated[str | None, Header(alias="Range")] = None,
    origin: Annotated[str | None, Header(alias="Origin")] = None,
):
    res = await db.execute(select(Exam).where(Exam.id == exam_id))
    exam = res.scalar_one_or_none()
    if not exam:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Exam not found.")
    if not exam.pdf_url:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="PDF not found.")
    if origin or request.method == "HEAD":
        return await proxy_r2_pdf_response(
            exam.pdf_url,
            method=request.method,
            range_header=range_hdr,
        )
    direct = generate_presigned_r2_url(exam.pdf_url, expires_in=3600)
    if direct:
        return RedirectResponse(url=direct, status_code=status.HTTP_307_TEMPORARY_REDIRECT)
    return await _serve_media(
        exam.pdf_url,
        default_ct="application/pdf",
        not_found_msg="PDF not found.",
        range_header=range_hdr,
    )
