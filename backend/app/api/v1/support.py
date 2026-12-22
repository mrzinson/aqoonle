import logging
from typing import Annotated

import httpx
from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field

from app.api.v1.auth import get_current_user
from app.core.config import get_settings
from app.db.models.user import User

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/support", tags=["Support & Reports"])


class IssueReportRequest(BaseModel):
    message: str = Field(..., min_length=5, max_length=2000)


@router.post("/report", status_code=status.HTTP_200_OK)
async def submit_issue_report(
    data: IssueReportRequest,
    current_user: Annotated[User, Depends(get_current_user)],
):
    """Forwards a student's issue report directly to the owner's Telegram bot."""
    settings = get_settings()
    text = data.message.strip()
    if len(text) < 5:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Fadlan faahfaahi ciladda aad aragtay.",
        )

    contact = current_user.phone or current_user.email or f"user#{current_user.id}"
    tg_text = (
        f"🛠️ *Aqoonle Issue Report*\n"
        f"• *Ardayga:* {current_user.name or 'Student'} (`{contact}`)\n"
        f"• *Fasalka:* Grade {current_user.grade or '-'} ({current_user.curriculum or '-'})\n\n"
        f"{text}"
    )

    if settings.TELEGRAM_BOT_TOKEN and settings.TELEGRAM_ADMIN_CHAT_ID:
        url = f"https://api.telegram.org/bot{settings.TELEGRAM_BOT_TOKEN}/sendMessage"
        try:
            async with httpx.AsyncClient(timeout=8.0) as client:
                await client.post(
                    url,
                    json={
                        "chat_id": settings.TELEGRAM_ADMIN_CHAT_ID,
                        "text": tg_text,
                        "parse_mode": "Markdown",
                    },
                )
        except Exception as exc:
            logger.warning("Failed to forward issue report to Telegram: %s", exc)

    logger.info("Issue report received from user_id=%s", current_user.id)
    return {"status": "ok", "message": "Mahadsanid! Warbixintaada waa la helay."}
