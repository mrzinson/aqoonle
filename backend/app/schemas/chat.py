from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class ChatHistoryItem(BaseModel):
    role: str = Field(..., pattern="^(user|assistant)$")
    content: str = Field(default="")


class ChatStreamRequest(BaseModel):
    message: str = Field(default="", max_length=4000)
    thread_id: int | None = None
    curriculum: str = Field(default="somaliland")
    grade: int = Field(default=12, ge=1, le=12)
    subject: str = Field(default="All Subjects", max_length=100)
    textbooks_only: bool = Field(default=False)
    history: list[ChatHistoryItem] = Field(default_factory=list, max_length=20)
    images_base64: list[str] = Field(default_factory=list, max_length=5)
    mode: str = Field(default="chat", pattern="^(chat|ask_ai)$")


class ThreadSummaryResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    title: str
    updated_at: datetime


class ThreadRenameRequest(BaseModel):
    title: str = Field(..., min_length=1, max_length=120)


class ChatMessageResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    role: str
    content: str
    attachments: list[str] | None = None
    sources: list[dict] | None = None
    is_internet_fallback: bool = False
    created_at: datetime


class ChatMessagePageResponse(BaseModel):
    messages: list[ChatMessageResponse]
    has_more: bool = False
