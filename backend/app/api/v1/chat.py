import asyncio
import json
import logging
from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, Request, Response, status
from fastapi.responses import StreamingResponse
from sqlalchemy import delete, desc, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.auth import get_current_user
from app.core.rate_limit import SlidingWindowRateLimiter
from app.core.security import decode_access_token
from app.db.models.chat import ChatMessage, ChatThread
from app.db.models.user import User
from app.db.session import async_session_factory, get_db
from app.schemas.chat import (
    ChatMessagePageResponse,
    ChatMessageResponse,
    ChatStreamRequest,
    ThreadRenameRequest,
    ThreadSummaryResponse,
)
from app.services.billing_service import (
    ChatEntitlement,
    EntitlementError,
    check_chat_entitlement,
    record_chat_usage,
)
from app.services.gemini_service import (
    GeminiRateLimitError,
    build_system_instruction,
    generate_thread_title,
    stream_gemini_chat,
)
from app.services.greeting_detector import derive_temporary_title, is_greeting_only
from app.services.rag_service import retrieve_book_context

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


@router.get("/threads/{thread_id}/messages", response_model=ChatMessagePageResponse)
async def list_thread_messages(
    thread_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
    limit: Annotated[int, Query(ge=1, le=50)] = 3,
    before_id: Annotated[int | None, Query(ge=1)] = None,
):
    """Loads paginated messages (latest first, returned oldest -> newest) for a thread."""
    thread_res = await db.execute(
        select(ChatThread).where(
            ChatThread.id == thread_id,
            ChatThread.user_id == current_user.id,
        )
    )
    thread = thread_res.scalar_one_or_none()
    if not thread:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Chat thread not found.")

    msg_stmt = select(ChatMessage).where(ChatMessage.thread_id == thread.id)
    if before_id is not None:
        msg_stmt = msg_stmt.where(ChatMessage.id < before_id)
    msg_stmt = msg_stmt.order_by(desc(ChatMessage.id)).limit(limit + 1)

    res = await db.execute(msg_stmt)
    rows = list(res.scalars().all())
    has_more = len(rows) > limit
    page_rows = list(reversed(rows[:limit]))
    return ChatMessagePageResponse(
        messages=[ChatMessageResponse.model_validate(m) for m in page_rows],
        has_more=has_more,
    )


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
    thread.title_locked = True
    thread.updated_at = datetime.now(UTC)
    await db.commit()
    await db.refresh(thread)
    return thread


@router.delete("/threads", status_code=status.HTTP_204_NO_CONTENT)
async def clear_all_threads(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    """Permanently deletes all chat threads and messages for the authenticated student."""
    await db.execute(delete(ChatThread).where(ChatThread.user_id == current_user.id))
    await db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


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


def _extract_optional_user_id(request: Request) -> int | None:
    """Extracts user_id synchronously from Bearer JWT without blocking on DB."""
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer "):
        return None
    token = auth_header.split(" ", 1)[1]
    payload = decode_access_token(token)
    if not payload or "sub" not in payload:
        return None
    try:
        return int(payload["sub"])
    except (ValueError, TypeError):
        return None


@router.post("/stream", dependencies=[Depends(_chat_limiter)])
async def stream_chat(
    data: ChatStreamRequest,
    request: Request,
):
    """
    Streams Aqoonle AI's response via Server-Sent Events (SSE).
    Returns StreamingResponse immediately so the client gets `status` right away
    while thread/message persistence happens inside the stream lifecycle.
    """
    if not data.message.strip() and not data.images_base64:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Message text or at least one image is required.",
        )

    user_id = _extract_optional_user_id(request)
    history_dicts = [{"role": h.role, "content": h.content} for h in data.history]

    async def event_generator():
        initial_phase = "reading_image" if data.images_base64 else "thinking"
        # Yield immediately so client exits "Sending..." state within milliseconds.
        yield _sse_event("status", {"phase": initial_phase})

        thread_id: int | None = data.thread_id
        thread_title: str | None = None
        should_generate_final_title = False
        student_name: str | None = None
        curriculum = data.curriculum
        grade = data.grade
        greeting_only = (not data.images_base64) and is_greeting_only(data.message)
        effective_images = list(data.images_base64)
        rag_context = ""
        rag_sources: list[dict] = []

        entitlement: ChatEntitlement | None = None
        if user_id is not None and async_session_factory is not None:
            try:
                async with async_session_factory() as db:
                    # If follow-up has no new image, pull recent image from this thread
                    if not effective_images and thread_id is not None and data.mode != "ask_ai":
                        recent_res = await db.execute(
                            select(ChatMessage.attachments)
                            .where(
                                ChatMessage.thread_id == thread_id,
                                ChatMessage.role == "user",
                            )
                            .order_by(desc(ChatMessage.id))
                            .limit(2)
                        )
                        for att in recent_res.scalars().all():
                            if isinstance(att, list) and att:
                                effective_images = [str(x) for x in att[:2] if x]
                                break

                    try:
                        entitlement = await check_chat_entitlement(
                            db,
                            user_id,
                            has_images=bool(effective_images),
                            mode=data.mode,
                        )
                    except EntitlementError as ent_err:
                        yield _sse_event(
                            "error",
                            {
                                "code": ent_err.code,
                                "message": ent_err.message,
                                "retry_after_seconds": ent_err.retry_after_seconds,
                            },
                        )
                        return

                    user_res = await db.execute(select(User).where(User.id == user_id))
                    current_user = user_res.scalar_one_or_none()
                    if current_user is not None:
                        student_name = current_user.name
                        if current_user.curriculum:
                            curriculum = current_user.curriculum
                        if current_user.grade:
                            grade = current_user.grade

                    if data.mode != "ask_ai" and not greeting_only and not effective_images:
                        try:
                            rag_res = await asyncio.wait_for(
                                retrieve_book_context(
                                    db,
                                    query=data.message,
                                    curriculum=curriculum,
                                    grade=grade,
                                    subject=data.subject,
                                ),
                                timeout=1.8,
                            )
                            rag_context = rag_res.context_block
                            rag_sources = rag_res.sources
                        except Exception as rag_exc:
                            logger.debug("RAG lookup skipped/timed out: %s", rag_exc)

                    if current_user is not None:

                        if data.mode != "ask_ai":
                            thread: ChatThread | None = None
                            if thread_id is not None:
                                t_res = await db.execute(
                                    select(ChatThread).where(
                                        ChatThread.id == thread_id,
                                        ChatThread.user_id == current_user.id,
                                    )
                                )
                                thread = t_res.scalar_one_or_none()

                            if thread is None:
                                thread = ChatThread(
                                    user_id=current_user.id,
                                    title="New Chat",
                                    title_locked=False,
                                    meaningful_user_count=0,
                                )
                                db.add(thread)
                                await db.flush()

                            if not thread.title_locked:
                                if greeting_only:
                                    if thread.meaningful_user_count == 0 and thread.title == "New Chat":
                                        thread.title = "Salaan"
                                else:
                                    thread.meaningful_user_count += 1
                                    if thread.title in ("New Chat", "Salaan"):
                                        thread.title = (
                                            derive_temporary_title(data.message)
                                            if data.message.strip()
                                            else "Image Study Question"
                                        )
                                    if thread.meaningful_user_count >= 2:
                                        should_generate_final_title = True

                            thread_id = thread.id
                            thread_title = thread.title

                            cleaned_images = [
                                img.split(",", 1)[-1].strip()
                                for img in data.images_base64[:5]
                                if img and img.strip()
                            ]
                            user_msg = ChatMessage(
                                thread_id=thread.id,
                                role="user",
                                content=data.message.strip(),
                                attachments=cleaned_images or None,
                            )
                            db.add(user_msg)
                            thread.updated_at = datetime.now(UTC)
                            await db.commit()
            except Exception as exc:
                logger.warning("Failed to persist user chat message: %s", exc)

        system_instruction = build_system_instruction(
            curriculum=curriculum,
            grade=grade,
            subject=data.subject,
            textbooks_only=data.textbooks_only,
            student_name=student_name,
        )
        if rag_context:
            system_instruction = f"{system_instruction}\n\n## Official Textbook Context\n{rag_context}"

        collected_chunks: list[str] = []
        usage_out: dict[str, int] = {"prompt_tokens": 0, "output_tokens": 0}
        try:
            async for chunk in stream_gemini_chat(
                message=data.message,
                history=history_dicts,
                images_base64=effective_images,
                system_instruction=system_instruction,
                api_key_override=entitlement.api_key if entitlement else None,
                candidate_keys=entitlement.candidate_keys if entitlement else None,
                model_override=entitlement.model_name if entitlement else None,
                max_output_tokens=entitlement.max_output_tokens if entitlement else 2048,
                is_free_trial=entitlement.is_free_trial if entitlement else False,
                usage_out=usage_out,
            ):
                collected_chunks.append(chunk)
                yield _sse_event("delta", {"text": chunk})
        except GeminiRateLimitError as rl_exc:
            yield _sse_event(
                "error",
                {
                    "code": "trial_pool_busy",
                    "message": (
                        f"Qorshaha bilaashka ah hadda waa mashquul. "
                        f"Fadlan sug {rl_exc.retry_after_seconds} ilbiriqsi."
                    ),
                    "retry_after_seconds": rl_exc.retry_after_seconds,
                },
            )
            return
        except Exception as exc:
            partial = "".join(collected_chunks).strip()
            if partial:
                logger.warning(
                    "Gemini stream ended early after %d chars (%s); keeping partial response.",
                    len(partial),
                    exc,
                )
            else:
                logger.error("Gemini streaming failed: %s", exc)
                yield _sse_event("error", {"message": "AI response interrupted. Please try again."})
                return

        full_text = "".join(collected_chunks).strip()
        if user_id is not None and full_text and async_session_factory is not None:
            try:
                async with async_session_factory() as db:
                    await record_chat_usage(
                        db,
                        user_id,
                        prompt_tokens=usage_out.get("prompt_tokens", 0),
                        output_tokens=usage_out.get("output_tokens", 0),
                        model_name=entitlement.model_name if entitlement else "gemini-3.5-flash-lite",
                        source=data.mode,
                    )
            except Exception as exc:
                logger.warning("Failed to record chat usage: %s", exc)

        if data.mode != "ask_ai" and thread_id is not None and full_text and async_session_factory is not None:
            try:
                async with async_session_factory() as db:
                    ai_msg = ChatMessage(
                        thread_id=thread_id,
                        role="assistant",
                        content=full_text,
                        sources=rag_sources or None,
                        is_internet_fallback=False,
                    )
                    db.add(ai_msg)
                    t_res = await db.execute(select(ChatThread).where(ChatThread.id == thread_id))
                    thread = t_res.scalar_one_or_none()
                    if thread is not None:
                        if should_generate_final_title and not thread.title_locked:
                            u_res = await db.execute(
                                select(ChatMessage.content)
                                .where(
                                    ChatMessage.thread_id == thread_id,
                                    ChatMessage.role == "user",
                                )
                                .order_by(ChatMessage.id)
                                .limit(5)
                            )
                            meaningful_msgs = [
                                c for c in u_res.scalars().all() if not is_greeting_only(c)
                            ]
                            combined_context = " | ".join(meaningful_msgs[:3]) or data.message
                            generated = await generate_thread_title(combined_context, full_text)
                            if generated:
                                thread.title = generated
                                thread.title_locked = True
                        thread_title = thread.title
                        thread.updated_at = datetime.now(UTC)
                    await db.commit()
            except Exception as exc:
                logger.warning("Failed to persist assistant chat message: %s", exc)

        yield _sse_event(
            "done",
            {
                "thread_id": thread_id,
                "title": thread_title,
                "sources": rag_sources,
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
