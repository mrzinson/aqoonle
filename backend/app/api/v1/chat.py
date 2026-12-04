import json
import logging
from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, Request, Response, status
from fastapi.responses import StreamingResponse
from sqlalchemy import desc, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.auth import get_current_user
from app.core.rate_limit import SlidingWindowRateLimiter
from app.core.security import decode_access_token
from app.db.models.chat import ChatMessage, ChatThread
from app.db.models.user import User
from app.db.session import get_db
from app.schemas.chat import (
    ChatMessageResponse,
    ChatStreamRequest,
    ThreadRenameRequest,
    ThreadSummaryResponse,
)
from app.services.gemini_service import build_system_instruction, stream_gemini_chat

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/chat", tags=["AI Study Chat"])

_chat_limiter = SlidingWindowRateLimiter(max_requests=30, window_seconds=60, key_prefix="chat:stream")


async def get_optional_user(
    request: Request,
    db: Annotated[AsyncSession, Depends(get_db)],
) -> User | None:
    """Returns authenticated User when Bearer JWT is valid, otherwise None for preview/guest."""
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer "):
        return None
    token = auth_header.split(" ", 1)[1]
    payload = decode_access_token(token)
    if not payload or "sub" not in payload:
        return None
    try:
        user_id = int(payload["sub"])
    except (ValueError, TypeError):
        return None
    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()
    return user if user and user.is_active else None


def _sse_event(event: str, data: dict) -> str:
    return f"event: {event}\ndata: {json.dumps(data, ensure_ascii=False)}\n\n"


@router.get("/threads", response_model=list[ThreadSummaryResponse])
async def list_threads(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
    limit: Annotated[int, Query(ge=1, le=50)] = 30,
):
    """Lists recent chat threads for the authenticated student (paginated/limited for scale)."""
    stmt = (
        select(ChatThread)
        .where(ChatThread.user_id == current_user.id)
        .order_by(desc(ChatThread.updated_at))
        .limit(limit)
    )
    res = await db.execute(stmt)
    return list(res.scalars().all())


@router.get("/threads/{thread_id}/messages", response_model=list[ChatMessageResponse])
async def list_thread_messages(
    thread_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
):
    """Loads messages for a single thread owned by the student."""
    thread_res = await db.execute(
        select(ChatThread).where(
            ChatThread.id == thread_id,
            ChatThread.user_id == current_user.id,
        )
    )
    thread = thread_res.scalar_one_or_none()
    if not thread:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Chat thread not found.")

    msg_stmt = (
        select(ChatMessage)
        .where(ChatMessage.thread_id == thread.id)
        .order_by(ChatMessage.created_at)
        .limit(limit)
    )
    res = await db.execute(msg_stmt)
    return list(res.scalars().all())


@router.patch("/threads/{thread_id}", response_model=ThreadSummaryResponse)
async def rename_thread(
    thread_id: int,
    data: ThreadRenameRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    res = await db.execute(
        select(ChatThread).where(
            ChatThread.id == thread_id,
            ChatThread.user_id == current_user.id,
        )
    )
    thread = res.scalar_one_or_none()
    if not thread:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Chat thread not found.")
    thread.title = data.title.strip()
    thread.updated_at = datetime.now(UTC)
    await db.commit()
    await db.refresh(thread)
    return thread


@router.delete("/threads/{thread_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_thread(
    thread_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    res = await db.execute(
        select(ChatThread).where(
            ChatThread.id == thread_id,
            ChatThread.user_id == current_user.id,
        )
    )
    thread = res.scalar_one_or_none()
    if not thread:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Chat thread not found.")
    await db.delete(thread)
    await db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/stream", dependencies=[Depends(_chat_limiter)])
async def stream_chat(
    data: ChatStreamRequest,
    current_user: Annotated[User | None, Depends(get_optional_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """
    Streams Aqoonle AI's response via Server-Sent Events (SSE).
    Persists thread & messages to Hostinger MySQL when authenticated.
    """
    if not data.message.strip() and not data.images_base64:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Message text or at least one image is required.",
        )

    thread: ChatThread | None = None
    if current_user is not None:
        if data.thread_id is not None:
            t_res = await db.execute(
                select(ChatThread).where(
                    ChatThread.id == data.thread_id,
                    ChatThread.user_id == current_user.id,
                )
            )
            thread = t_res.scalar_one_or_none()

        if thread is None:
            title_src = data.message.strip() or "Image Study Question"
            thread = ChatThread(
                user_id=current_user.id,
                title=title_src[:64],
            )
            db.add(thread)
            await db.flush()

        user_msg = ChatMessage(
            thread_id=thread.id,
            role="user",
            content=data.message.strip() or f"[{len(data.images_base64)} image(s) attached]",
        )
        db.add(user_msg)
        thread.updated_at = datetime.now(UTC)
        await db.commit()

    system_instruction = build_system_instruction(
        curriculum=(current_user.curriculum if current_user and current_user.curriculum else data.curriculum),
        grade=(current_user.grade if current_user and current_user.grade else data.grade),
        subject=data.subject,
        textbooks_only=data.textbooks_only,
        student_name=current_user.name if current_user else None,
    )

    history_dicts = [{"role": h.role, "content": h.content} for h in data.history]

    async def event_generator():
        initial_phase = "reading_image" if data.images_base64 else "thinking"
        yield _sse_event("status", {"phase": initial_phase})

        collected_chunks: list[str] = []
        try:
            async for chunk in stream_gemini_chat(
                message=data.message,
                history=history_dicts,
                images_base64=data.images_base64,
                system_instruction=system_instruction,
            ):
                collected_chunks.append(chunk)
                yield _sse_event("delta", {"text": chunk})
        except Exception as exc:
            logger.error("Gemini streaming failed: %s", exc)
            yield _sse_event("error", {"message": "AI response interrupted. Please try again."})
            return

        full_text = "".join(collected_chunks).strip()
        if thread is not None and full_text:
            ai_msg = ChatMessage(
                thread_id=thread.id,
                role="assistant",
                content=full_text,
                sources=None,
                is_internet_fallback=False,
            )
            db.add(ai_msg)
            thread.updated_at = datetime.now(UTC)
            await db.commit()

        yield _sse_event(
            "done",
            {
                "thread_id": thread.id if thread else None,
                "sources": [],
            },
        )

    return StreamingResponse(
        event_generator(),
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "X-Accel-Buffering": "no",
        },
    )
