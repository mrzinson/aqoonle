"""
Copies all book & exam covers and PDFs from the legacy R2 bucket into the new `aqoonle` R2 bucket.
Uses existing `backend/.venv` dependencies (`httpx`, `pymysql`) — no extra packages required.

Usage (PowerShell):
  $env:SRC_R2_BUCKET="old-bucket-name"
  # Optional if old bucket is on another Cloudflare account or uses a public URL:
  # $env:SRC_R2_PUBLIC_BASE_URL="https://pub-xxxx.r2.dev"
  # (Or set SRC_R2_ACCOUNT_ID, SRC_R2_ACCESS_KEY_ID, SRC_R2_SECRET_ACCESS_KEY)
  backend\\.venv\\Scripts\\python.exe ingestion\\copy_r2_bucket_files.py
"""

import hashlib
import hmac
import os
import sys
import time
import urllib.parse
from datetime import UTC, datetime
from pathlib import Path

import httpx
import pymysql

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "backend"))

from ingestion.optimize_pdfs import list_r2_objects  # noqa: E402

from app.core.config import get_settings  # noqa: E402
from app.services.storage_service import extract_r2_object_key  # noqa: E402


def _hmac_sha256(key: bytes, msg: str) -> bytes:
    return hmac.new(key, msg.encode(), hashlib.sha256).digest()


def _sign_r2_request(
    *,
    method: str,
    host: str,
    canonical_uri: str,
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
        f"{method}\n{canonical_uri}\n\n{canonical_headers}\n{signed_headers}\n{payload_hash}"
    )

    algorithm = "AWS4-HMAC-SHA256"
    credential_scope = f"{date_stamp}/auto/s3/aws4_request"
    string_to_sign = (
        f"{algorithm}\n{amz_date}\n{credential_scope}\n"
        f"{hashlib.sha256(canonical_request.encode()).hexdigest()}"
    )
    k_date = _hmac_sha256(f"AWS4{secret_key}".encode(), date_stamp)
    k_region = _hmac_sha256(k_date, "auto")
    k_service = _hmac_sha256(k_region, "s3")
    k_signing = _hmac_sha256(k_service, "aws4_request")
    sig = hmac.new(k_signing, string_to_sign.encode(), hashlib.sha256).hexdigest()

    return {
        "Host": host,
        "x-amz-content-sha256": payload_hash,
        "x-amz-date": amz_date,
        "Authorization": (
            f"{algorithm} Credential={access_key}/{credential_scope}, "
            f"SignedHeaders={signed_headers}, Signature={sig}"
        ),
    }


def _collect_keys(settings) -> list[str]:
    conn = pymysql.connect(
        host=settings.DB_HOST,
        port=settings.DB_PORT,
        user=settings.DB_USER,
        password=settings.DB_PASSWORD or "",
        database=settings.DB_NAME,
        charset="utf8mb4",
        connect_timeout=20,
    )
    keys: set[str] = set()
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT cover_url, pdf_url FROM books")
            for c, p in cur.fetchall():
                for raw in (c, p):
                    k = extract_r2_object_key(raw)
                    if k:
                        keys.add(k)
            cur.execute("SELECT cover_url, pdf_url FROM exams")
            for c, p in cur.fetchall():
                for raw in (c, p):
                    k = extract_r2_object_key(raw)
                    if k:
                        keys.add(k)
    finally:
        conn.close()
    return sorted(keys)


def main() -> None:
    settings = get_settings()
    dst_account = (settings.R2_ACCOUNT_ID or "").strip()
    dst_ak = (settings.R2_ACCESS_KEY_ID or "").strip()
    dst_sk = (settings.R2_SECRET_ACCESS_KEY or "").strip()
    dst_bucket = (settings.R2_BUCKET or "aqoonle").strip()

    if not all([dst_account, dst_ak, dst_sk, dst_bucket]):
        raise RuntimeError("Destination R2_ACCOUNT_ID/ACCESS_KEY/SECRET/BUCKET must be set in .env")

    src_proxy = os.environ.get("SRC_DOWNLOAD_PROXY_URL", "").strip()
    src_public = os.environ.get("SRC_R2_PUBLIC_BASE_URL", "").strip().rstrip("/")
    src_account = os.environ.get("SRC_R2_ACCOUNT_ID", dst_account).strip()
    src_ak = os.environ.get("SRC_R2_ACCESS_KEY_ID", dst_ak).strip()
    src_sk = os.environ.get("SRC_R2_SECRET_ACCESS_KEY", dst_sk).strip()
    src_bucket = os.environ.get("SRC_R2_BUCKET", "").strip()

    if not src_proxy and not src_public and not src_bucket:
        raise RuntimeError(
            "Set SRC_DOWNLOAD_PROXY_URL, SRC_R2_BUCKET, or SRC_R2_PUBLIC_BASE_URL before running."
        )

    keys = _collect_keys(settings)
    existing_objs = list_r2_objects(settings)
    missing_keys = [k for k in keys if k not in existing_objs]
    # Fetch covers & smaller exam PDFs before remaining large textbooks so exams become usable immediately
    priority_order = ("books_images/", "exams_images/", "exams_pdfs/", "books_pdfs/")
    missing_keys.sort(
        key=lambda k: (
            next((i for i, p in enumerate(priority_order) if k.startswith(p)), 99),
            k,
        )
    )
    print(
        f"Found {len(keys)} R2 object keys in Aqoonle DB "
        f"({len(keys) - len(missing_keys)} already in R2, {len(missing_keys)} remaining).",
        flush=True,
    )

    if not missing_keys:
        print("All keys are already present in R2!")
        return

    dst_host = f"{dst_account}.r2.cloudflarestorage.com"
    src_host = f"{src_account}.r2.cloudflarestorage.com"

    copied = 0
    skipped = len(keys) - len(missing_keys)
    failed = 0
    total_bytes = 0

    with httpx.Client(
        timeout=httpx.Timeout(connect=30.0, read=240.0, write=600.0, pool=30.0),
        follow_redirects=True,
    ) as client:
        for idx, key in enumerate(missing_keys, start=1):
            print(f"[{idx}/{len(missing_keys)}] Downloading {key}...", flush=True)
            encoded_key = "/".join(urllib.parse.quote(p, safe="") for p in key.split("/"))
            dst_uri = f"/{dst_bucket}/{encoded_key}"

            try:
                # Download from source
                if src_proxy:
                    quoted_key = urllib.parse.quote(key, safe="")
                    src_resp = client.get(f"{src_proxy}{quoted_key}")
                elif src_public:
                    src_resp = client.get(f"{src_public}/{encoded_key}")
                else:
                    src_uri = f"/{src_bucket}/{encoded_key}"
                    src_headers = _sign_r2_request(
                        method="GET",
                        host=src_host,
                        canonical_uri=src_uri,
                        access_key=src_ak,
                        secret_key=src_sk,
                    )
                    src_resp = client.get(f"https://{src_host}{src_uri}", headers=src_headers)

                if src_resp.status_code != 200:
                    body_preview = src_resp.text[:240]
                    print(f"[{idx}/{len(missing_keys)}] MISSING ({src_resp.status_code}): {key}", flush=True)
                    failed += 1
                    if src_resp.status_code == 403 and "cap exceeded" in body_preview.lower():
                        print(
                            "STOPPED: Backblaze B2 daily download bandwidth cap reached. Re-run tomorrow to resume.",
                            flush=True,
                        )
                        break
                    continue

                ct = src_resp.headers.get("content-type", "application/octet-stream")
                put_headers = _sign_r2_request(
                    method="PUT",
                    host=dst_host,
                    canonical_uri=dst_uri,
                    access_key=dst_ak,
                    secret_key=dst_sk,
                    payload=src_resp.content,
                )
                put_headers["Content-Type"] = ct
                put_resp = client.put(
                    f"https://{dst_host}{dst_uri}",
                    headers=put_headers,
                    content=src_resp.content,
                )
                if put_resp.status_code in (200, 201):
                    copied += 1
                    total_bytes += len(src_resp.content)
                    print(
                        f"[{idx}/{len(missing_keys)}] Copied ({len(src_resp.content) / (1024 * 1024):.2f} MB; "
                        f"session total {total_bytes / (1024 * 1024):.1f} MB)",
                        flush=True,
                    )
                else:
                    print(
                        f"[{idx}/{len(missing_keys)}] PUT ERROR ({put_resp.status_code}): {put_resp.text[:160]}",
                        flush=True,
                    )
                    failed += 1
            except Exception as exc:
                print(f"[{idx}/{len(missing_keys)}] RETRYING after error: {exc}", flush=True)
                time.sleep(2.5)
                try:
                    if src_proxy:
                        quoted_key = urllib.parse.quote(key, safe="")
                        src_resp = client.get(f"{src_proxy}{quoted_key}")
                    elif src_public:
                        src_resp = client.get(f"{src_public}/{encoded_key}")
                    else:
                        src_uri = f"/{src_bucket}/{encoded_key}"
                        src_headers = _sign_r2_request(
                            method="GET",
                            host=src_host,
                            canonical_uri=src_uri,
                            access_key=src_ak,
                            secret_key=src_sk,
                        )
                        src_resp = client.get(f"https://{src_host}{src_uri}", headers=src_headers)
                    if src_resp.status_code == 200:
                        ct = src_resp.headers.get("content-type", "application/octet-stream")
                        put_headers = _sign_r2_request(
                            method="PUT",
                            host=dst_host,
                            canonical_uri=dst_uri,
                            access_key=dst_ak,
                            secret_key=dst_sk,
                            payload=src_resp.content,
                        )
                        put_headers["Content-Type"] = ct
                        put_resp = client.put(
                            f"https://{dst_host}{dst_uri}",
                            headers=put_headers,
                            content=src_resp.content,
                        )
                        if put_resp.status_code in (200, 201):
                            copied += 1
                            total_bytes += len(src_resp.content)
                            print(
                                f"[{idx}/{len(missing_keys)}] Copied on retry ({len(src_resp.content) / (1024 * 1024):.2f} MB; "
                                f"session total {total_bytes / (1024 * 1024):.1f} MB)",
                                flush=True,
                            )
                            continue
                    print(f"[{idx}/{len(missing_keys)}] ERROR after retry: status={src_resp.status_code}", flush=True)
                except Exception as exc2:
                    print(f"[{idx}/{len(missing_keys)}] ERROR after retry: {exc2}", flush=True)
                failed += 1

    print(
        f"Done! copied={copied}, skipped={skipped}, failed={failed}, downloaded_mb={total_bytes / (1024 * 1024):.1f}",
        flush=True,
    )


if __name__ == "__main__":
    main()
