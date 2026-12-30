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


_R2_CLIENT: httpx.AsyncClient | None = None


def _get_r2_client() -> httpx.AsyncClient:
    """Shared persistent HTTPX client so R2 fetches reuse TLS keep-alive connections."""
    global _R2_CLIENT
    if _R2_CLIENT is None or _R2_CLIENT.is_closed:
        _R2_CLIENT = httpx.AsyncClient(
            timeout=httpx.Timeout(60.0, connect=15.0),
            limits=httpx.Limits(max_connections=32, max_keepalive_connections=16),
            follow_redirects=True,
        )
    return _R2_CLIENT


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


def generate_presigned_r2_url(raw_url_or_key: str, *, expires_in: int = 3600) -> str | None:
    """
    Generates a direct Cloudflare R2 URL (public base URL or SigV4 presigned GET URL)
    so clients stream large PDFs directly from Cloudflare's edge with HTTP Range support.
    """
    if raw_url_or_key.startswith("http://") or raw_url_or_key.startswith("https://"):
        return raw_url_or_key

    key = extract_r2_object_key(raw_url_or_key)
    if not key:
        return None

    settings = get_settings()
    encoded_key = "/".join(urllib.parse.quote(part, safe="") for part in key.split("/"))

    if settings.R2_PUBLIC_BASE_URL:
        base = settings.R2_PUBLIC_BASE_URL.rstrip("/")
        return f"{base}/{encoded_key}"

    if not (
        settings.R2_ACCOUNT_ID
        and settings.R2_ACCESS_KEY_ID
        and settings.R2_SECRET_ACCESS_KEY
        and settings.R2_BUCKET
    ):
        return None

    host = f"{settings.R2_ACCOUNT_ID.strip()}.r2.cloudflarestorage.com"
    canonical_uri = f"/{settings.R2_BUCKET.strip()}/{encoded_key}"
    now = datetime.now(UTC)
    amz_date = now.strftime("%Y%m%dT%H%M%SZ")
    date_stamp = now.strftime("%Y%m%d")
    credential_scope = f"{date_stamp}/auto/s3/aws4_request"
    credential = f"{settings.R2_ACCESS_KEY_ID.strip()}/{credential_scope}"

    query_params = [
        ("X-Amz-Algorithm", "AWS4-HMAC-SHA256"),
        ("X-Amz-Credential", credential),
        ("X-Amz-Date", amz_date),
        ("X-Amz-Expires", str(expires_in)),
        ("X-Amz-SignedHeaders", "host"),
    ]
    canonical_querystring = "&".join(
        f"{urllib.parse.quote(k, safe='')}={urllib.parse.quote(v, safe='')}"
        for k, v in sorted(query_params)
    )
    canonical_headers = f"host:{host}\n"
    canonical_request = (
        f"GET\n"
        f"{canonical_uri}\n"
        f"{canonical_querystring}\n"
        f"{canonical_headers}\n"
        f"host\n"
        f"UNSIGNED-PAYLOAD"
    )
    string_to_sign = (
        f"AWS4-HMAC-SHA256\n"
        f"{amz_date}\n"
        f"{credential_scope}\n"
        f"{hashlib.sha256(canonical_request.encode()).hexdigest()}"
    )
    k_date = _hmac_sha256(f"AWS4{settings.R2_SECRET_ACCESS_KEY.strip()}".encode(), date_stamp)
    k_region = _hmac_sha256(k_date, "auto")
    k_service = _hmac_sha256(k_region, "s3")
    k_signing = _hmac_sha256(k_service, "aws4_request")
    signature = hmac.new(k_signing, string_to_sign.encode(), hashlib.sha256).hexdigest()

    return f"https://{host}{canonical_uri}?{canonical_querystring}&X-Amz-Signature={signature}"


async def fetch_r2_object(raw_url_or_key: str) -> tuple[bytes, str] | None:
    """
    Fetches an object (PDF or cover image) from Cloudflare R2 using SigV4 or R2_PUBLIC_BASE_URL.
    Returns `(content_bytes, content_type)` or `None` if not found / unconfigured.
    """
    settings = get_settings()
    client = _get_r2_client()
    if raw_url_or_key.startswith("http://") or raw_url_or_key.startswith("https://"):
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
        resp = await client.get(url, headers=headers)
        if resp.status_code == 200:
            ct = resp.headers.get("content-type", "application/octet-stream")
            return resp.content, ct
        return None

    if settings.R2_PUBLIC_BASE_URL:
        base = settings.R2_PUBLIC_BASE_URL.rstrip("/")
        resp = await client.get(f"{base}/{encoded_key}")
        if resp.status_code == 200:
            ct = resp.headers.get("content-type", "application/octet-stream")
            return resp.content, ct
        return None

    return None


async def proxy_r2_pdf_response(
    raw_url_or_key: str,
    *,
    method: str = "GET",
    range_header: str | None = None,
    default_content_type: str = "application/pdf",
):
    """
    Streams an R2 object (PDF with Range support or WebP page image) through FastAPI
    so browser/Flutter Web clients get proper CORS + 206 Partial Content headers.
    """
    from fastapi import HTTPException, Response, status
    from fastapi.responses import StreamingResponse

    url = generate_presigned_r2_url(raw_url_or_key, expires_in=3600)
    if not url:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Faylkan hadda diyaar ma aha. Fadlan dib u tijaabi.",
        )

    req_headers: dict[str, str] = {}
    if range_header:
        req_headers["Range"] = range_header

    client = _get_r2_client()
    if method.upper() == "HEAD":
        r = await client.head(url, headers=req_headers)
        if r.status_code >= 400:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND
                if r.status_code == 404
                else status.HTTP_503_SERVICE_UNAVAILABLE,
                detail="Faylkan hadda diyaar ma aha.",
            )
        out_headers = {
            "Accept-Ranges": r.headers.get("accept-ranges", "bytes"),
            "Cache-Control": "public, max-age=604800",
        }
        if "content-length" in r.headers:
            out_headers["Content-Length"] = r.headers["content-length"]
        return Response(
            content=b"",
            status_code=r.status_code,
            media_type=r.headers.get("content-type", default_content_type),
            headers=out_headers,
        )

    stream_ctx = client.stream("GET", url, headers=req_headers)
    r = await stream_ctx.__aenter__()
    if r.status_code >= 400:
        err_code = r.status_code
        await stream_ctx.__aexit__(None, None, None)
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND
            if err_code == 404
            else status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Faylkan hadda diyaar ma aha.",
        )

    out_headers = {
        "Accept-Ranges": r.headers.get("accept-ranges", "bytes"),
        "Cache-Control": "public, max-age=604800",
    }
    if "content-length" in r.headers:
        out_headers["Content-Length"] = r.headers["content-length"]
    if "content-range" in r.headers:
        out_headers["Content-Range"] = r.headers["content-range"]

    async def _body_iter():
        try:
            async for chunk in r.aiter_bytes(chunk_size=65536):
                yield chunk
        finally:
            await stream_ctx.__aexit__(None, None, None)

    return StreamingResponse(
        _body_iter(),
        status_code=r.status_code,
        media_type=r.headers.get("content-type", default_content_type),
        headers=out_headers,
    )
