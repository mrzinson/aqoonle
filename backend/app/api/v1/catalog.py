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
    rows = res.scalars().all()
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
            page_count=b.page_count,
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
    rows = res.scalars().all()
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
