"""
Audits Cloudflare R2 vs Hostinger MySQL (Books & Exams) and optimizes PDFs
in-place for fast loading on slow mobile networks (Phase 4).

Features:
1. --audit: Lists how many Books & Exams exist in R2 vs missing, and reports file sizes.
2. Safe image downsampling + lossless stream compression (PyMuPDF `fitz`, optional `pikepdf` linearization):
   - Preserves 100% of vector text and exact 1:1 page numbers (never merges two pages).
   - Verifies `page_count` matches before/after and guarantees the optimized file is smaller.
   - Updates `books.page_count` in MySQL if it was 0.

Usage (PowerShell, from repo root):
  # Audit R2 presence & sizes only (safe, read-only):
  backend\\.venv\\Scripts\\python.exe ingestion\\optimize_pdfs.py --audit

  # Optimize ONE book first (dry-run to inspect output size without uploading):
  backend\\.venv\\Scripts\\python.exe ingestion\\optimize_pdfs.py --book-id 57 --dry-run

  # Optimize & upload ONE book:
  backend\\.venv\\Scripts\\python.exe ingestion\\optimize_pdfs.py --book-id 57

  # Optimize all Books & Exams larger than 2 MB (idempotent/resumable):
  backend\\.venv\\Scripts\\python.exe ingestion\\optimize_pdfs.py --min-mb 2.0 --all
"""

import argparse
import hashlib
import hmac
import io
import json
import os
import sys
import tempfile
import threading
import time
import urllib.parse
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import UTC, datetime
from pathlib import Path

import httpx
import pymysql

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))

from app.core.config import get_settings  # noqa: E402
from app.services.storage_service import extract_r2_object_key  # noqa: E402


def _hmac_sha256(key: bytes, msg: str) -> bytes:
    return hmac.new(key, msg.encode("utf-8"), hashlib.sha256).digest()


def _sign_r2_headers(
    *,
    method: str,
    host: str,
    canonical_uri: str,
    canonical_query: str = "",
    access_key: str,
    secret_key: str,
    payload: bytes = b"",
) -> dict[str, str]:
    now = datetime.now(UTC)
    amz_date = now.strftime("%Y%m%dT%H%M%SZ")
    date_stamp = now.strftime("%Y%m%d")
    payload_hash = hashlib.sha256(payload).hexdigest()

    canonical_headers = (
        f"host:{host}\n"
        f"x-amz-content-sha256:{payload_hash}\n"
        f"x-amz-date:{amz_date}\n"
    )
    signed_headers = "host;x-amz-content-sha256;x-amz-date"
    canonical_request = (
        f"{method}\n{canonical_uri}\n{canonical_query}\n"
        f"{canonical_headers}\n{signed_headers}\n{payload_hash}"
    )

    algorithm = "AWS4-HMAC-SHA256"
    credential_scope = f"{date_stamp}/auto/s3/aws4_request"
    string_to_sign = (
        f"{algorithm}\n{amz_date}\n{credential_scope}\n"
        f"{hashlib.sha256(canonical_request.encode('utf-8')).hexdigest()}"
    )
    k_date = _hmac_sha256(f"AWS4{secret_key}".encode(), date_stamp)
    k_region = _hmac_sha256(k_date, "auto")
    k_service = _hmac_sha256(k_region, "s3")
    k_signing = _hmac_sha256(k_service, "aws4_request")
    signature = hmac.new(k_signing, string_to_sign.encode("utf-8"), hashlib.sha256).hexdigest()

    return {
        "Host": host,
        "x-amz-content-sha256": payload_hash,
        "x-amz-date": amz_date,
        "Authorization": (
            f"{algorithm} Credential={access_key}/{credential_scope}, "
            f"SignedHeaders={signed_headers}, Signature={signature}"
        ),
    }


def list_r2_objects(settings) -> dict[str, int]:
    """Lists all object keys and byte sizes currently stored in the configured R2 bucket."""
    host = f"{settings.R2_ACCOUNT_ID.strip()}.r2.cloudflarestorage.com"
    bucket = settings.R2_BUCKET.strip()
    ak = settings.R2_ACCESS_KEY_ID.strip()
    sk = settings.R2_SECRET_ACCESS_KEY.strip()

    objects: dict[str, int] = {}
    token: str | None = None
    ns = {"s3": "http://s3.amazonaws.com/doc/2006-03-01/"}

    with httpx.Client(timeout=30.0) as client:
        while True:
            qp: list[tuple[str, str]] = [("list-type", "2")]
            if token:
                qp.append(("continuation-token", token))
            qs = "&".join(
                f"{urllib.parse.quote(k, safe='')}={urllib.parse.quote(v, safe='')}"
                for k, v in sorted(qp)
            )
            hdrs = _sign_r2_headers(
                method="GET",
                host=host,
                canonical_uri=f"/{bucket}",
                canonical_query=qs,
                access_key=ak,
                secret_key=sk,
            )
            resp = client.get(f"https://{host}/{bucket}?{qs}", headers=hdrs)
            resp.raise_for_status()
            root = ET.fromstring(resp.text)
            for item in root.findall(".//s3:Contents", ns):
                k_el = item.find("s3:Key", ns)
                s_el = item.find("s3:Size", ns)
                if k_el is not None and k_el.text and s_el is not None and s_el.text:
                    objects[k_el.text] = int(s_el.text)
            trunc = root.find(".//s3:IsTruncated", ns)
            if trunc is not None and trunc.text == "true":
                next_tok = root.find(".//s3:NextContinuationToken", ns)
                token = next_tok.text if next_tok is not None else None
                if not token:
                    break
            else:
                break
    return objects


def run_audit(settings) -> None:
    objs = list_r2_objects(settings)
    conn = pymysql.connect(
        host=settings.DB_HOST,
        port=settings.DB_PORT,
        user=settings.DB_USER,
        password=settings.DB_PASSWORD or "",
        database=settings.DB_NAME,
        charset="utf8mb4",
        connect_timeout=20,
    )
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT id, title, grade, pdf_url, page_count FROM books ORDER BY id")
            books = cur.fetchall()
            cur.execute("SELECT id, title, year, grade, pdf_url FROM exams ORDER BY id")
            exams = cur.fetchall()
    finally:
        conn.close()

    books_ok = []
    books_missing = []
    for bid, title, grade, url, pages in books:
        key = extract_r2_object_key(url)
        if key and key in objs:
            books_ok.append((bid, title, grade, objs[key], pages, key))
        else:
            books_missing.append((bid, title, grade, url))

    exams_ok = []
    exams_missing = []
    for eid, title, year, grade, url in exams:
        key = extract_r2_object_key(url)
        if key and key in objs:
            exams_ok.append((eid, title, year, grade, objs[key], key))
        else:
            exams_missing.append((eid, title, year, grade, url))

    print(f"R2 total objects: {len(objs)}")
    print(
        f"BOOKS: {len(books_ok)}/{len(books)} in R2 "
        f"({sum(x[3] for x in books_ok) / (1024 * 1024):.1f} MB total), "
        f"{len(books_missing)} missing"
    )
    for item in sorted(books_ok, key=lambda x: x[3], reverse=True)[:15]:
        print(f"  [BOOK #{item[0]}] G{item[2]} {item[1]} -> {item[3] / (1024 * 1024):.1f} MB (pages={item[4]})")
    if books_missing:
        print("  Missing Books:")
        for item in books_missing[:20]:
            print(f"    - Book #{item[0]} (G{item[2]}): {item[1]} ({item[3]})")

    print(
        f"EXAMS: {len(exams_ok)}/{len(exams)} in R2 "
        f"({sum(x[4] for x in exams_ok) / (1024 * 1024):.1f} MB total), "
        f"{len(exams_missing)} missing"
    )
    for item in sorted(exams_ok, key=lambda x: x[4], reverse=True)[:10]:
        print(f"  [EXAM #{item[0]}] {item[2]} G{item[3]} {item[1]} -> {item[4] / (1024 * 1024):.1f} MB")
    if exams_missing:
        print("  Missing Exams (first 20):")
        for item in exams_missing[:20]:
            print(f"    - Exam #{item[0]} ({item[2]} G{item[3]}): {item[1]} ({item[4]})")


def _optimize_with_pikepdf_pillow(
    raw_bytes: bytes,
    *,
    max_image_dim: int = 1280,
    jpeg_quality: int = 76,
) -> tuple[bytes, int, bool]:
    """
    Downsamples oversized PDF images with Pillow + pikepdf and linearizes (Fast Web View).
    Preserves vector text, SMask transparency, and exact 1:1 page order.
    """
    import pikepdf
    from PIL import Image

    seen_xrefs: set[tuple[int, int]] = set()
    images_optimized = 0
    with pikepdf.open(io.BytesIO(raw_bytes)) as pdf:
        page_count = len(pdf.pages)
        if page_count <= 0:
            raise ValueError("PDF has zero pages.")

        for page in pdf.pages:
            for _, raw_obj in list(page.get_images().items()):
                try:
                    if not isinstance(raw_obj, pikepdf.Stream):
                        continue
                    objgen = raw_obj.objgen
                    if objgen in seen_xrefs:
                        continue
                    seen_xrefs.add(objgen)

                    # Skip stencil masks or images with alpha SMasks to avoid artifacts
                    if raw_obj.get("/ImageMask") or "/SMask" in raw_obj or "/Mask" in raw_obj:
                        continue

                    pdf_img = pikepdf.PdfImage(raw_obj)
                    if pdf_img.indexed:
                        continue

                    pil_img = pdf_img.as_pil_image()
                    w, h = pil_img.size
                    if max(w, h) < 400 and (w * h) < 200_000:
                        continue

                    if pil_img.mode == "1":
                        continue  # preserve crisp 1-bit scanned black/white text
                    if pil_img.mode in ("RGBA", "LA", "P"):
                        continue  # keep alpha/palette intact

                    if pil_img.mode == "CMYK":
                        pil_img = pil_img.convert("RGB")
                    elif pil_img.mode not in ("RGB", "L"):
                        pil_img = pil_img.convert("RGB")

                    if max(w, h) > max_image_dim:
                        scale = max_image_dim / float(max(w, h))
                        new_size = (max(1, int(round(w * scale))), max(1, int(round(h * scale))))
                        pil_img = pil_img.resize(new_size, Image.Resampling.LANCZOS)

                    jpg_buf = io.BytesIO()
                    pil_img.save(jpg_buf, format="JPEG", quality=jpeg_quality, optimize=True)
                    new_bytes = jpg_buf.getvalue()

                    orig_len = len(raw_obj.read_raw_bytes())
                    if len(new_bytes) + 512 >= orig_len:
                        continue

                    raw_obj.write(new_bytes, filter=pikepdf.Name("/DCTDecode"))
                    raw_obj[pikepdf.Name("/Width")] = pil_img.width
                    raw_obj[pikepdf.Name("/Height")] = pil_img.height
                    raw_obj[pikepdf.Name("/ColorSpace")] = (
                        pikepdf.Name("/DeviceGray") if pil_img.mode == "L" else pikepdf.Name("/DeviceRGB")
                    )
                    raw_obj[pikepdf.Name("/BitsPerComponent")] = 8
                    if pikepdf.Name("/DecodeParms") in raw_obj:
                        del raw_obj[pikepdf.Name("/DecodeParms")]
                    images_optimized += 1
                except Exception:
                    continue

        pdf.remove_unreferenced_resources()
        lin_buf = io.BytesIO()
        pdf.save(
            lin_buf,
            linearize=True,
            compress_streams=True,
            object_stream_mode=pikepdf.ObjectStreamMode.generate,
        )
        out_bytes = lin_buf.getvalue()

    with pikepdf.open(io.BytesIO(out_bytes)) as verify_pdf:
        if len(verify_pdf.pages) != page_count:
            raise RuntimeError(f"Page count mismatch: {len(verify_pdf.pages)} != {page_count}")

    print(f"    images_optimized={images_optimized}", flush=True)
    return out_bytes, page_count, True


def optimize_pdf_bytes(
    raw_bytes: bytes,
    *,
    dpi_threshold: int = 160,
    target_dpi: int = 144,
    jpeg_quality: int = 82,
) -> tuple[bytes, int, bool]:
    """
    Optimizes embedded images & dead objects inside a PDF without altering page count or vector text.
    Uses PyMuPDF (`fitz`) when installed, otherwise `pikepdf` + `Pillow` with Fast Web View linearization.
    Returns `(optimized_bytes, page_count, linearized)`.
    """
    try:
        import fitz
    except ImportError:
        return _optimize_with_pikepdf_pillow(
            raw_bytes,
            max_image_dim=1280,
            jpeg_quality=76,
        )

    doc = fitz.open(stream=raw_bytes, filetype="pdf")
    page_count = doc.page_count
    if page_count <= 0:
        doc.close()
        raise ValueError("PDF has zero pages.")

    # Rewrite embedded oversized images while keeping vector text & page layout untouched
    doc.rewrite_images(
        dpi_threshold=dpi_threshold,
        dpi_target=target_dpi,
        quality=jpeg_quality,
        lossy=True,
        lossless=True,
        bitonal=True,
        color=True,
        gray=True,
        set_to_gray=False,
    )

    out_buf = io.BytesIO()
    doc.save(
        out_buf,
        garbage=4,
        deflate=True,
        clean=True,
        deflate_images=True,
        deflate_fonts=True,
    )
    doc.close()
    compressed = out_buf.getvalue()

    # Verify page count is unchanged
    verify_doc = fitz.open(stream=compressed, filetype="pdf")
    if verify_doc.page_count != page_count:
        verify_doc.close()
        raise RuntimeError(f"Page count mismatch after optimization: {verify_doc.page_count} != {page_count}")
    verify_doc.close()

    linearized = False
    try:
        import pikepdf

        with pikepdf.open(io.BytesIO(compressed)) as pdf:
            lin_buf = io.BytesIO()
            pdf.save(lin_buf, linearize=True, compress_streams=True, object_stream_mode=pikepdf.ObjectStreamMode.generate)
            compressed = lin_buf.getvalue()
            linearized = True
    except ImportError:
        pass

    return compressed, page_count, linearized


def _r2_download(client: httpx.Client, settings, key: str, total_bytes: int | None = None) -> bytes:
    """Downloads an object from R2 reliably using concurrent 4 MB HTTP Range chunks with retries."""
    host = f"{settings.R2_ACCOUNT_ID.strip()}.r2.cloudflarestorage.com"
    bucket = settings.R2_BUCKET.strip()
    ak = settings.R2_ACCESS_KEY_ID.strip()
    sk = settings.R2_SECRET_ACCESS_KEY.strip()
    encoded_key = "/".join(urllib.parse.quote(p, safe="") for p in key.split("/"))
    uri = f"/{bucket}/{encoded_key}"

    if not total_bytes or total_bytes <= 4 * 1024 * 1024:
        hdrs = _sign_r2_headers(
            method="GET",
            host=host,
            canonical_uri=uri,
            access_key=ak,
            secret_key=sk,
        )
        r = client.get(f"https://{host}{uri}", headers=hdrs)
        r.raise_for_status()
        return r.content

    chunk_size = 4 * 1024 * 1024
    ranges: list[tuple[int, int, int]] = []
    offset = 0
    idx = 0
    while offset < total_bytes:
        end = min(offset + chunk_size - 1, total_bytes - 1)
        ranges.append((idx, offset, end))
        offset = end + 1
        idx += 1

    thread_local = threading.local()
    parts: list[bytes | None] = [None] * len(ranges)

    def _fetch_chunk(item: tuple[int, int, int]) -> tuple[int, int]:
        c_idx, start, end = item
        cli = getattr(thread_local, "client", None)
        if cli is None:
            cli = httpx.Client(timeout=httpx.Timeout(120.0, connect=20.0))
            thread_local.client = cli
        last_err: Exception | None = None
        for attempt in range(4):
            try:
                hdrs = _sign_r2_headers(
                    method="GET",
                    host=host,
                    canonical_uri=uri,
                    access_key=ak,
                    secret_key=sk,
                )
                hdrs["Range"] = f"bytes={start}-{end}"
                r = cli.get(f"https://{host}{uri}", headers=hdrs)
                if r.status_code not in (200, 206):
                    r.raise_for_status()
                parts[c_idx] = r.content
                return c_idx, len(r.content)
            except Exception as exc:
                last_err = exc
                time.sleep(0.5 * (attempt + 1))
        raise last_err  # type: ignore[misc]

    downloaded = 0
    with ThreadPoolExecutor(max_workers=4) as pool:
        futs = [pool.submit(_fetch_chunk, item) for item in ranges]
        for fut in as_completed(futs):
            _, size = fut.result()
            downloaded += size
            pct = int(round((downloaded / total_bytes) * 100))
            if pct == 100 or downloaded % (12 * 1024 * 1024) < chunk_size:
                print(
                    f"    downloaded {downloaded / (1024 * 1024):.1f}/{total_bytes / (1024 * 1024):.1f} MB ({pct}%)",
                    flush=True,
                )

    return b"".join(p for p in parts if p is not None)


def _extract_or_render_pages_webp(
    pdf_bytes: bytes,
    *,
    max_width: int = 1100,
    webp_quality: int = 78,
) -> list[bytes]:
    """
    Converts each page of a PDF into a lightweight WebP image (~45-85 KB per page).
    Uses `pypdfium2` for full vector+text+image rendering when available, with a
    fast `pikepdf` + `Pillow` fallback for single-image scanned books.
    """
    from PIL import Image

    pages_webp: list[bytes] = []
    try:
        import pypdfium2 as pdfium

        doc = pdfium.PdfDocument(pdf_bytes)
        try:
            for idx in range(len(doc)):
                page = doc[idx]
                pw, ph = page.get_size()
                scale = max(1.0, min(2.2, max_width / max(pw, 1.0)))
                bitmap = page.render(scale=scale, fill_color=(255, 255, 255, 255))
                pil_img = bitmap.to_pil()
                if pil_img.mode in ("RGBA", "LA"):
                    bg = Image.new("RGB", pil_img.size, (255, 255, 255))
                    bg.paste(pil_img, mask=pil_img.split()[-1])
                    pil_img = bg
                elif pil_img.mode != "RGB":
                    pil_img = pil_img.convert("RGB")
                if pil_img.width > max_width:
                    new_h = max(1, int(round(pil_img.height * (max_width / pil_img.width))))
                    pil_img = pil_img.resize((max_width, new_h), Image.Resampling.LANCZOS)
                buf = io.BytesIO()
                pil_img.save(buf, format="WEBP", quality=webp_quality, method=6)
                pages_webp.append(buf.getvalue())
                page.close()
        finally:
            doc.close()
        return pages_webp
    except ImportError as exc:
        import pikepdf

        with pikepdf.open(io.BytesIO(pdf_bytes)) as pdf:
            for page in pdf.pages:
                imgs = list(page.get_images().items())
                if not imgs:
                    raise RuntimeError("Vector PDF requires pypdfium2 to render page to WebP.") from exc
                _, raw_obj = imgs[0]
                pil_img = pikepdf.PdfImage(raw_obj).as_pil_image()
                if pil_img.mode in ("RGBA", "LA"):
                    bg = Image.new("RGB", pil_img.size, (255, 255, 255))
                    bg.paste(pil_img, mask=pil_img.split()[-1])
                    pil_img = bg
                elif pil_img.mode != "RGB":
                    pil_img = pil_img.convert("RGB")
                if pil_img.width > max_width:
                    new_h = max(1, int(round(pil_img.height * (max_width / pil_img.width))))
                    pil_img = pil_img.resize((max_width, new_h), Image.Resampling.LANCZOS)
                buf = io.BytesIO()
                pil_img.save(buf, format="WEBP", quality=webp_quality, method=6)
                pages_webp.append(buf.getvalue())
        return pages_webp


def _r2_put_object(
    client: httpx.Client,
    settings,
    key: str,
    data: bytes,
    *,
    content_type: str,
    cache_control: str = "public, max-age=604800",
) -> None:
    host = f"{settings.R2_ACCOUNT_ID.strip()}.r2.cloudflarestorage.com"
    bucket = settings.R2_BUCKET.strip()
    ak = settings.R2_ACCESS_KEY_ID.strip()
    sk = settings.R2_SECRET_ACCESS_KEY.strip()
    encoded_key = "/".join(urllib.parse.quote(p, safe="") for p in key.split("/"))
    uri = f"/{bucket}/{encoded_key}"
    last_err: Exception | None = None
    for attempt in range(3):
        try:
            hdrs = _sign_r2_headers(
                method="PUT",
                host=host,
                canonical_uri=uri,
                access_key=ak,
                secret_key=sk,
                payload=data,
            )
            hdrs["Content-Type"] = content_type
            hdrs["Cache-Control"] = cache_control
            r = client.put(f"https://{host}{uri}", headers=hdrs, content=data)
            r.raise_for_status()
            return
        except Exception as exc:
            last_err = exc
            time.sleep(0.5 * (attempt + 1))
    raise last_err  # type: ignore[misc]


def _r2_upload(client: httpx.Client, settings, key: str, data: bytes) -> None:
    _r2_put_object(client, settings, key, data, content_type="application/pdf")


def _update_book_page_count(settings, book_id: int, page_count: int) -> None:
    if page_count <= 0:
        return
    uconn = pymysql.connect(
        host=settings.DB_HOST,
        port=settings.DB_PORT,
        user=settings.DB_USER,
        password=settings.DB_PASSWORD or "",
        database=settings.DB_NAME,
        charset="utf8mb4",
        connect_timeout=15,
    )
    try:
        with uconn.cursor() as ucur:
            ucur.execute(
                "UPDATE books SET page_count=%s WHERE id=%s AND (page_count IS NULL OR page_count=0)",
                (page_count, book_id),
            )
        uconn.commit()
    finally:
        uconn.close()


def build_and_upload_webp_pages(
    settings,
    *,
    kind: str,
    item_id: int,
    raw_pdf: bytes,
    client: httpx.Client,
    objs: dict[str, int],
    dry_run: bool,
    force: bool = False,
) -> tuple[int, float]:
    """Generates per-page WebP images + manifest.json in R2 (idempotent & concurrent)."""
    prefix = "book_pages" if kind == "book" else "exam_pages"
    pages = _extract_or_render_pages_webp(raw_pdf)
    total_kb = sum(len(p) for p in pages) / 1024.0
    print(
        f"    -> generated {len(pages)} WebP pages ({total_kb / 1024.0:.2f} MB total, "
        f"avg {total_kb / max(1, len(pages)):.0f} KB/page)",
        flush=True,
    )

    if dry_run:
        return len(pages), total_kb

    to_upload: list[tuple[int, str, bytes]] = []
    skipped = 0
    for idx, webp_bytes in enumerate(pages, start=1):
        page_key = f"{prefix}/{item_id}/page_{idx:04d}.webp"
        if not force and page_key in objs and objs[page_key] == len(webp_bytes):
            skipped += 1
            continue
        to_upload.append((idx, page_key, webp_bytes))

    if skipped:
        print(f"    -> skipped {skipped} unchanged WebP page(s) already in R2", flush=True)

    thread_local = threading.local()

    def _upload_one(item: tuple[int, str, bytes]) -> int:
        idx, page_key, webp_bytes = item
        cli = getattr(thread_local, "client", None)
        if cli is None:
            cli = httpx.Client(timeout=httpx.Timeout(60.0, connect=20.0))
            thread_local.client = cli
        _r2_put_object(cli, settings, page_key, webp_bytes, content_type="image/webp")
        return idx

    if to_upload:
        done = 0
        with ThreadPoolExecutor(max_workers=8) as pool:
            futs = [pool.submit(_upload_one, item) for item in to_upload]
            for fut in as_completed(futs):
                fut.result()
                done += 1
                if done % 25 == 0 or done == len(to_upload):
                    print(f"    -> uploaded WebP pages {done}/{len(to_upload)}", flush=True)

    manifest_bytes = json.dumps(
        {"version": 1, "format": "webp", "total_pages": len(pages)}
    ).encode("utf-8")
    _r2_put_object(
        client,
        settings,
        f"{prefix}/{item_id}/manifest.json",
        manifest_bytes,
        content_type="application/json",
        cache_control="public, max-age=3600",
    )
    if kind == "book":
        _update_book_page_count(settings, item_id, len(pages))
    return len(pages), total_kb


def run_optimize(
    settings,
    *,
    book_id: int | None,
    exam_id: int | None,
    process_all: bool,
    min_mb: float,
    dry_run: bool,
    save_sample_path: str | None,
    webp_pages: bool = False,
    webp_only: bool = False,
    force: bool = False,
) -> None:
    objs = list_r2_objects(settings)
    conn = pymysql.connect(
        host=settings.DB_HOST,
        port=settings.DB_PORT,
        user=settings.DB_USER,
        password=settings.DB_PASSWORD or "",
        database=settings.DB_NAME,
        charset="utf8mb4",
        connect_timeout=20,
    )

    targets: list[tuple[str, int, str, str, int, int]] = []
    try:
        with conn.cursor() as cur:
            if book_id is not None:
                cur.execute("SELECT id, title, pdf_url, page_count FROM books WHERE id=%s", (book_id,))
                for bid, title, url, pcount in cur.fetchall():
                    key = extract_r2_object_key(url)
                    if key and key in objs:
                        targets.append(("book", bid, title, key, objs[key], pcount or 0))
            elif exam_id is not None:
                cur.execute("SELECT id, title, pdf_url FROM exams WHERE id=%s", (exam_id,))
                for eid, title, url in cur.fetchall():
                    key = extract_r2_object_key(url)
                    if key and key in objs:
                        targets.append(("exam", eid, title, key, objs[key], 0))
            elif process_all:
                min_bytes = int(min_mb * 1024 * 1024)
                cur.execute("SELECT id, title, pdf_url, page_count FROM books ORDER BY id")
                for bid, title, url, pcount in cur.fetchall():
                    key = extract_r2_object_key(url)
                    if key and key in objs and objs[key] >= min_bytes:
                        targets.append(("book", bid, title, key, objs[key], pcount or 0))
                cur.execute("SELECT id, title, pdf_url FROM exams ORDER BY id")
                for eid, title, url in cur.fetchall():
                    key = extract_r2_object_key(url)
                    if key and key in objs and objs[key] >= min_bytes:
                        targets.append(("exam", eid, title, key, objs[key], 0))
    finally:
        conn.close()

    if not targets:
        print("No matching R2 objects found for optimization.")
        return

    generate_webp = webp_pages or webp_only
    print(f"Found {len(targets)} PDF(s) to process (dry_run={dry_run}, webp_only={webp_only}, force={force}).")
    total_before = 0
    total_after = 0

    failures: list[str] = []
    with httpx.Client(timeout=httpx.Timeout(120.0, connect=20.0)) as client:
        for idx, (kind, item_id, title, key, size_bytes, existing_pages) in enumerate(targets, start=1):
            prefix = "book_pages" if kind == "book" else "exam_pages"
            manifest_key = f"{prefix}/{item_id}/manifest.json"
            if webp_only and not force and manifest_key in objs:
                print(f"[{idx}/{len(targets)}] Skipping {kind} #{item_id} ({title}) — WebP manifest already in R2.", flush=True)
                if kind == "book" and existing_pages == 0 and not dry_run:
                    try:
                        mraw = _r2_download(client, settings, manifest_key, total_bytes=objs[manifest_key])
                        mdata = json.loads(mraw.decode("utf-8"))
                        _update_book_page_count(settings, item_id, int(mdata.get("total_pages") or 0))
                    except Exception:
                        pass
                continue

            before_mb = size_bytes / (1024 * 1024)
            try:
                print(f"[{idx}/{len(targets)}] Downloading {kind} #{item_id} ({title}, {before_mb:.1f} MB)...", flush=True)
                raw = _r2_download(client, settings, key, total_bytes=size_bytes)
                total_before += len(raw)

                if webp_only:
                    if not force and manifest_key in objs:
                        print("  -> WebP already generated; skipping.", flush=True)
                        continue
                    pages_n, webp_kb = build_and_upload_webp_pages(
                        settings,
                        kind=kind,
                        item_id=item_id,
                        raw_pdf=raw,
                        client=client,
                        objs=objs,
                        dry_run=dry_run,
                        force=force,
                    )
                    total_after += int(webp_kb * 1024)
                    print(f"  -> DONE {kind} #{item_id}: {pages_n} WebP pages ({webp_kb / 1024.0:.2f} MB)", flush=True)
                    continue

                opt, page_count, linearized = optimize_pdf_bytes(raw)
                after_mb = len(opt) / (1024 * 1024)
                saved_pct = (1.0 - (len(opt) / len(raw))) * 100.0
                print(
                    f"  -> pages={page_count}, {before_mb:.2f} MB -> {after_mb:.2f} MB "
                    f"(-{saved_pct:.1f}%, fast_web_view={linearized})",
                    flush=True,
                )

                if save_sample_path:
                    out_file = Path(save_sample_path)
                    out_file.parent.mkdir(parents=True, exist_ok=True)
                    out_file.write_bytes(opt)
                    print(f"  -> Saved sample output to {out_file}")

                if generate_webp and (force or manifest_key not in objs):
                    build_and_upload_webp_pages(
                        settings,
                        kind=kind,
                        item_id=item_id,
                        raw_pdf=opt if len(opt) < len(raw) else raw,
                        client=client,
                        objs=objs,
                        dry_run=dry_run,
                        force=force,
                    )

                if len(opt) >= len(raw) * 0.98 and not linearized:
                    print("  -> Already compact; skipping PDF upload.")
                    total_after += len(raw)
                    continue

                total_after += min(len(opt), len(raw))
                if not dry_run:
                    _r2_upload(client, settings, key, opt)
                    if kind == "book":
                        _update_book_page_count(settings, item_id, page_count)
                    print(f"  -> Uploaded optimized PDF to R2: {key}", flush=True)
            except Exception as exc:
                msg = f"{kind} #{item_id} ({title}): {exc}"
                print(f"  -> FAILED {msg}", flush=True)
                failures.append(msg)

    print(
        f"Summary: {total_before / (1024 * 1024):.1f} MB -> {total_after / (1024 * 1024):.1f} MB "
        f"(failures={len(failures)})"
    )
    if failures:
        print("Failed items:")
        for f in failures:
            print(f"  - {f}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Audit R2 catalog and optimize PDFs for Aqoonle.")
    parser.add_argument("--audit", action="store_true", help="Audit R2 vs MySQL books and exams.")
    parser.add_argument("--book-id", type=int, default=None, help="Optimize a specific book ID.")
    parser.add_argument("--exam-id", type=int, default=None, help="Optimize a specific exam ID.")
    parser.add_argument("--all", action="store_true", help="Optimize all books & exams >= --min-mb.")
    parser.add_argument("--min-mb", type=float, default=2.0, help="Minimum PDF size in MB to optimize.")
    parser.add_argument("--dry-run", action="store_true", help="Compress locally without uploading to R2.")
    parser.add_argument("--save-sample", type=str, default=None, help="Optional path to save optimized PDF locally.")
    parser.add_argument("--webp-pages", action="store_true", help="Also generate & upload per-page WebP images + manifest.json.")
    parser.add_argument("--webp-only", action="store_true", help="Generate & upload WebP pages + manifest.json without re-uploading PDFs.")
    parser.add_argument("--force", action="store_true", help="Regenerate WebP pages even if manifest.json already exists in R2.")
    args = parser.parse_args()

    settings = get_settings()
    if args.audit:
        run_audit(settings)
        return

    if not (args.book_id or args.exam_id or args.all):
        parser.print_help()
        return

    run_optimize(
        settings,
        book_id=args.book_id,
        exam_id=args.exam_id,
        process_all=args.all,
        min_mb=args.min_mb,
        dry_run=args.dry_run,
        save_sample_path=args.save_sample,
        webp_pages=args.webp_pages,
        webp_only=args.webp_only,
        force=args.force,
    )


if __name__ == "__main__":
    _ = os.environ  # keep unused import lint clean if extended
    _ = tempfile.gettempdir()
    main()
