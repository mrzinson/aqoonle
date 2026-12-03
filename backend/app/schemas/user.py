from datetime import datetime

from pydantic import BaseModel, Field


class UserBase(BaseModel):
    name: str | None = None
    curriculum: str | None = Field(None, description="'somaliland' or 'somalia_federal'")
    state: str | None = Field(None, description="'puntland', 'banaadir', etc.")
    grade: int | None = Field(None, ge=1, le=12, description="Student grade 1 - 12")
    language: str = Field(default="so", description="Primary UI language: 'so' or 'en'")


class UserUpdate(BaseModel):
    name: str | None = None
    curriculum: str | None = None
    state: str | None = None
    grade: int | None = Field(None, ge=1, le=12)
    language: str | None = None


class UserResponse(BaseModel):
    id: int
    phone: str | None = None
    email: str | None = None
    name: str | None = None
    curriculum: str | None = None
    state: str | None = None
    grade: int | None = None
    language: str
    created_at: datetime

    class Config:
        from_attributes = True
