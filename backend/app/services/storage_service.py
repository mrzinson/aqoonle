import hashlib
import hmac
import urllib.parse
from datetime import UTC, datetime

import httpx

from app.core.config import get_settings


def extract_r2_object_key(raw_url_or_key: str | None) -> str | None:
    """Extracts a clean R2 object key from `/download?key=...`, full URLs, or bare keys."""
    if not raw_url_or_key:
        return None
    val = raw_url_or_key.strip()
    if not val:
        return None
    if val.startswith("/download?"):
        parsed = urllib.parse.urlparse(val)
        qs = urllib.parse.parse_qs(parsed.query)
        keys = qs.get("key")
        if keys and keys[0].strip():
            return urllib.parse.unquote(keys[0].strip()).lstrip("/")
        return None
    if val.startswith("http://") or val.startswith("https://"):
        parsed = urllib.parse.urlparse(val)
        return parsed.path.lstrip("/")
    return val.lstrip("/")


def _hmac_sha256(key: bytes, msg: str) -> bytes:
    return hmac.new(key, msg.encode("utf-8"), hashlib.sha256).digest()


def _sign_r2_headers(
    *,
    method: str,
    host: str,
    canonical_uri: str,
    access_key: str,
    secret_key: str,
    region: str = "auto",
    service: str = "s3",
) -> dict[str, str]:
    now = datetime.now(UTC)
    amz_date = now.strftime("%Y%m%dT%H%M%SZ")
    date_stamp = now.strftime("%Y%m%d")
    payload_hash = hashlib.sha256(b"").hexdigest()

    canonical_headers = (
        f"host:{host}\n"
        f"x-amz-content-sha256:{payload_hash}\n"
        f"x-amz-date:{amz_date}\n"
    )
    signed_headers = "host;x-amz-content-sha256;x-amz-date"
    canonical_request = (
        f"{method}\n"
        f"{canonical_uri}\n"
        f"\n"
        f"{canonical_headers}\n"
        f"{signed_headers}\n"
        f"{payload_hash}"
    )

    algorithm = "AWS4-HMAC-SHA256"
    credential_scope = f"{date_stamp}/{region}/{service}/aws4_request"
    string_to_sign = (
        f"{algorithm}\n"
        f"{amz_date}\n"
        f"{credential_scope}\n"
        f"{hashlib.sha256(canonical_request.encode('utf-8')).hexdigest()}"
    )

    k_date = _hmac_sha256(f"AWS4{secret_key}".encode(), date_stamp)
    k_region = _hmac_sha256(k_date, region)
    k_service = _hmac_sha256(k_region, service)
    k_signing = _hmac_sha256(k_service, "aws4_request")
    signature = hmac.new(k_signing, string_to_sign.encode("utf-8"), hashlib.sha256).hexdigest()

    authorization = (
        f"{algorithm} Credential={access_key}/{credential_scope}, "
        f"SignedHeaders={signed_headers}, Signature={signature}"
    )
    return {
        "Host": host,
        "x-amz-content-sha256": payload_hash,
        "x-amz-date": amz_date,
        "Authorization": authorization,
    }


async def fetch_r2_object(raw_url_or_key: str) -> tuple[bytes, str] | None:
    """
    Fetches an object (PDF or cover image) from Cloudflare R2 using SigV4 or R2_PUBLIC_BASE_URL.
    Returns `(content_bytes, content_type)` or `None` if not found / unconfigured.
    """
    settings = get_settings()
    if raw_url_or_key.startswith("http://") or raw_url_or_key.startswith("https://"):
        async with httpx.AsyncClient(timeout=60.0, follow_redirects=True) as client:
            resp = await client.get(raw_url_or_key)
            if resp.status_code == 200:
                ct = resp.headers.get("content-type", "application/octet-stream")
                return resp.content, ct
            return None

    key = extract_r2_object_key(raw_url_or_key)
    if not key:
        return None

    encoded_key = "/".join(urllib.parse.quote(part, safe="") for part in key.split("/"))

    if (
        settings.R2_ACCOUNT_ID
        and settings.R2_ACCESS_KEY_ID
        and settings.R2_SECRET_ACCESS_KEY
        and settings.R2_BUCKET
    ):
        host = f"{settings.R2_ACCOUNT_ID.strip()}.r2.cloudflarestorage.com"
        canonical_uri = f"/{settings.R2_BUCKET.strip()}/{encoded_key}"
        headers = _sign_r2_headers(
            method="GET",
            host=host,
            canonical_uri=canonical_uri,
            access_key=settings.R2_ACCESS_KEY_ID.strip(),
            secret_key=settings.R2_SECRET_ACCESS_KEY.strip(),
        )
        url = f"https://{host}{canonical_uri}"
        async with httpx.AsyncClient(timeout=60.0) as client:
            resp = await client.get(url, headers=headers)
            if resp.status_code == 200:
                ct = resp.headers.get("content-type", "application/octet-stream")
                return resp.content, ct
            return None

    if settings.R2_PUBLIC_BASE_URL:
        base = settings.R2_PUBLIC_BASE_URL.rstrip("/")
        async with httpx.AsyncClient(timeout=60.0, follow_redirects=True) as client:
            resp = await client.get(f"{base}/{encoded_key}")
            if resp.status_code == 200:
                ct = resp.headers.get("content-type", "application/octet-stream")
                return resp.content, ct
            return None

    return None
