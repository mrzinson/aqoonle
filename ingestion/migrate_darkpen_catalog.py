"""
Idempotent migration script: copies books & exams metadata from the source MySQL DB
into Aqoonle's MySQL database (normalizing curriculum, grade, subject, and R2 object keys).

Usage (PowerShell):
  $env:SOURCE_DB_HOST="..."
  $env:SOURCE_DB_NAME="..."
  $env:SOURCE_DB_USER="..."
  $env:SOURCE_DB_PASSWORD="..."
  backend\\.venv\\Scripts\\python.exe ingestion\\migrate_darkpen_catalog.py
"""

import os
import re
import sys
import urllib.parse
from pathlib import Path

import pymysql

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))

from app.core.config import get_settings  # noqa: E402


def _normalize_curriculum(country: str | None) -> str:
    raw = (country or "").strip().lower()
    if "somaliland" in raw:
        return "somaliland"
    return "somalia_federal"


def _normalize_grade(raw_grade: str | None) -> int:
    raw = (raw_grade or "").strip().lower()
    m = re.search(r"form\s*(\d+)", raw)
    if m:
        form_num = int(m.group(1))
        return max(9, min(12, 8 + form_num))
    m2 = re.search(r"(\d+)", raw)
    if m2:
        return max(1, min(12, int(m2.group(1))))
    return 12


def _normalize_subject(category: str | None, title: str | None) -> str:
    cat = (category or "").strip()
    low = cat.lower()
    title_low = (title or "").strip().lower()
    if low.startswith("english"):
        return "English"
    if low.startswith("arabic"):
        return "Arabic"
    if low in ("suugaan", "af-soomaali", "af soomaali", "somali"):
        return "Somali"
    if low in ("islamic", "islamic studies", "tarbiya"):
        return "Islamic Studies"
    if low in ("maths", "math", "mathematics"):
        return "Mathematics"
    if low == "general":
        if "techno" in title_low:
            return "Technology"
        if "business" in title_low:
            return "Business"
        return "General"
    return cat or "General"


def _detect_language(subject: str, title: str) -> str:
    low_sub = subject.lower()
    low_title = title.lower()
    if "arabic" in low_sub or "carabi" in low_title:
        return "ar"
    if "somali" in low_sub or "soomaali" in low_title or "afsoom" in low_title:
        return "so"
    return "en"


def _extract_key(raw: str | None) -> str | None:
    if not raw:
        return None
    val = raw.strip()
    if not val:
        return None
    if val.startswith("/download?"):
        parsed = urllib.parse.urlparse(val)
        qs = urllib.parse.parse_qs(parsed.query)
        keys = qs.get("key")
        if keys and keys[0].strip():
            return urllib.parse.unquote(keys[0].strip()).lstrip("/")
        return None
    return val


def main() -> None:
    src_host = os.environ["SOURCE_DB_HOST"]
    src_port = int(os.environ.get("SOURCE_DB_PORT", "3306"))
    src_db = os.environ["SOURCE_DB_NAME"]
    src_user = os.environ["SOURCE_DB_USER"]
    src_pw = os.environ["SOURCE_DB_PASSWORD"]

    settings = get_settings()
    if not all([settings.DB_HOST, settings.DB_NAME, settings.DB_USER]):
        raise RuntimeError("Target Aqoonle DB settings are missing in .env")

    src_conn = pymysql.connect(
        host=src_host,
        port=src_port,
        user=src_user,
        password=src_pw,
        database=src_db,
        charset="utf8mb4",
        cursorclass=pymysql.cursors.DictCursor,
        connect_timeout=20,
    )
    with src_conn.cursor() as s_cur:
        s_cur.execute(
            "SELECT title, category, grade, country, region_state, image_url, pdf_url FROM books"
        )
        book_rows = s_cur.fetchall()
        s_cur.execute(
            "SELECT title, category, year, grade, country, region_state, image_url, pdf_url FROM exams"
        )
        exam_rows = s_cur.fetchall()
    src_conn.close()

    dst_conn = pymysql.connect(
        host=settings.DB_HOST,
        port=settings.DB_PORT,
        user=settings.DB_USER,
        password=settings.DB_PASSWORD or "",
        database=settings.DB_NAME,
        charset="utf8mb4",
        cursorclass=pymysql.cursors.DictCursor,
        connect_timeout=20,
    )

    books_inserted = 0
    books_updated = 0
    exams_inserted = 0
    exams_updated = 0

    try:
        with dst_conn.cursor() as d_cur:
            for row in book_rows:
                title = (row["title"] or "").strip()[:255]
                curriculum = _normalize_curriculum(row["country"])
                state = (row["region_state"] or "").strip() or None
                grade = _normalize_grade(row["grade"])
                subject = _normalize_subject(row["category"], title)[:100]
                language = _detect_language(subject, title)
                cover_key = _extract_key(row["image_url"])
                pdf_key = _extract_key(row["pdf_url"])

                d_cur.execute(
                    "SELECT id FROM books WHERE curriculum=%s AND grade=%s AND subject=%s AND title=%s LIMIT 1",
                    (curriculum, grade, subject, title),
                )
                existing = d_cur.fetchone()
                if existing:
                    d_cur.execute(
                        "UPDATE books SET state=%s, language=%s, cover_url=%s, pdf_url=%s, updated_at=UTC_TIMESTAMP() WHERE id=%s",
                        (state, language, cover_key, pdf_key, existing["id"]),
                    )
                    books_updated += 1
                else:
                    d_cur.execute(
                        """
                        INSERT INTO books (title, curriculum, state, grade, subject, language, cover_url, pdf_url, page_count, created_at, updated_at)
                        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, 0, UTC_TIMESTAMP(), UTC_TIMESTAMP())
                        """,
                        (title, curriculum, state, grade, subject, language, cover_key, pdf_key),
                    )
                    books_inserted += 1

            for row in exam_rows:
                title = (row["title"] or "").strip()[:255]
                curriculum = _normalize_curriculum(row["country"])
                state = (row["region_state"] or "").strip() or None
                grade = _normalize_grade(row["grade"])
                subject = _normalize_subject(row["category"], title)[:100]
                year_match = re.search(r"(\d{4})", str(row["year"] or ""))
                year = int(year_match.group(1)) if year_match else 2024
                cover_key = _extract_key(row["image_url"])
                pdf_key = _extract_key(row["pdf_url"])

                d_cur.execute(
                    "SELECT id FROM exams WHERE curriculum=%s AND year=%s AND grade=%s AND subject=%s AND title=%s LIMIT 1",
                    (curriculum, year, grade, subject, title),
                )
                existing = d_cur.fetchone()
                if existing:
                    d_cur.execute(
                        "UPDATE exams SET state=%s, cover_url=%s, pdf_url=%s WHERE id=%s",
                        (state, cover_key, pdf_key, existing["id"]),
                    )
                    exams_updated += 1
                else:
                    d_cur.execute(
                        """
                        INSERT INTO exams (curriculum, state, year, grade, subject, title, cover_url, pdf_url, duration_minutes, created_at)
                        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, 90, UTC_TIMESTAMP())
                        """,
                        (curriculum, state, year, grade, subject, title, cover_key, pdf_key),
                    )
                    exams_inserted += 1

        dst_conn.commit()
    finally:
        dst_conn.close()

    print(
        f"Migration complete: books(inserted={books_inserted}, updated={books_updated}), "
        f"exams(inserted={exams_inserted}, updated={exams_updated})"
    )


if __name__ == "__main__":
    main()
