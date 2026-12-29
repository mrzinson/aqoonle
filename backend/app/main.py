import asyncio
import logging
from contextlib import asynccontextmanager, suppress

import httpx
from fastapi import FastAPI, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.api.v1.billing import process_telegram_callback
from app.api.v1.health import router as root_health_router
from app.api.v1.legal import router as legal_router
from app.api.v1.router import api_router
from app.core.config import get_settings
from app.db.session import async_session_factory

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

settings = get_settings()


async def _telegram_dev_poller() -> None:
    """Allows Approve/Reject buttons in Telegram to work on localhost during development."""
    token = settings.TELEGRAM_BOT_TOKEN
    if not token or async_session_factory is None:
        return
    offset = 0
    url = f"https://api.telegram.org/bot{token}/getUpdates"
    async with httpx.AsyncClient(timeout=25.0) as client:
        while True:
            try:
                resp = await client.get(
                    url,
                    params={
                        "offset": offset,
                        "timeout": 15,
                        "allowed_updates": '["callback_query"]',
                    },
                )
                if resp.status_code == 409:
                    # Webhook is already configured; stop dev polling gracefully.
                    return
                if resp.status_code == 200:
                    data = resp.json()
                    for upd in data.get("result") or []:
                        offset = max(offset, int(upd.get("update_id", 0)) + 1)
                        cq = upd.get("callback_query")
                        if isinstance(cq, dict):
                            async with async_session_factory() as db:
                                await process_telegram_callback(db, cq)
            except asyncio.CancelledError:
                raise
            except Exception as exc:
                logger.debug("Telegram dev poller tick error: %s", exc)
                await asyncio.sleep(3)


@asynccontextmanager
async def lifespan(app: FastAPI):
    settings.validate_startup()
    logger.info(f"Starting {settings.APP_NAME} API in {settings.APP_ENV} mode...")
    poller_task: asyncio.Task[None] | None = None
    if not settings.is_production and settings.TELEGRAM_BOT_TOKEN:
        poller_task = asyncio.create_task(_telegram_dev_poller())
    yield
    if poller_task is not None:
        poller_task.cancel()
        with suppress(asyncio.CancelledError):
            await poller_task
    logger.info(f"Shutting down {settings.APP_NAME} API...")


app = FastAPI(
    title="Aqoonle API",
    description="Backend API for Aqoonle — AI-powered learning app for Somali students",
    version="1.0.0",
    docs_url="/docs" if not settings.is_production else None,
    redoc_url="/redoc" if not settings.is_production else None,
    lifespan=lifespan,
)

# CORS setup
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_origin_regex=None
    if settings.is_production
    else r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$",
    allow_credentials=True,
    allow_methods=["GET", "HEAD", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type", "Range", "If-Range"],
    expose_headers=["Accept-Ranges", "Content-Range", "Content-Length", "Content-Type"],
)

# Global consistent error format
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error("Unhandled error on %s %s: %s", request.method, request.url.path, exc, exc_info=exc)
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={
            "error": "server_error",
            "message": "Khalad ayaa ka dhacay adeegga. Fadlan dib iskugu day."
            if settings.is_production
            else str(exc),
        },
    )


# Root health redirect
@app.get("/", tags=["Health"])
async def root():
    return {
        "app": settings.APP_NAME,
        "status": "online",
        "version": "1.0.0",
        "docs": "/docs" if not settings.is_production else "disabled",
    }


# Include V1 API
app.include_router(api_router, prefix=settings.API_V1_PREFIX)
# Also include /health directly on root for Render health checks
app.include_router(root_health_router)
# Include /privacy and /delete-account for Google Play Store & Apple App Store
app.include_router(legal_router)
