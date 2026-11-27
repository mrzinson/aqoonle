from datetime import datetime
from typing import Optional
from pydantic import BaseModel, Field


class UserBase(BaseModel):
    name: Optional[str] = None
    curriculum: Optional[str] = Field(None, description="'somaliland' or 'somalia_federal'")
    state: Optional[str] = Field(None, description="'puntland', 'banaadir', etc.")
    grade: Optional[int] = Field(None, ge=1, le=12, description="Student grade 1 - 12")
    language: str = Field(default="so", description="Primary UI language: 'so' or 'en'")


class UserUpdate(BaseModel):
    name: Optional[str] = None
    curriculum: Optional[str] = None
    state: Optional[str] = None
    grade: Optional[int] = Field(None, ge=1, le=12)
    language: Optional[str] = None


class UserResponse(BaseModel):
    id: int
    phone: Optional[str] = None
    email: Optional[str] = None
    name: Optional[str] = None
    curriculum: Optional[str] = None
    state: Optional[str] = None
    grade: Optional[int] = None
    language: str
    created_at: datetime

    class Config:
        from_attributes = True
