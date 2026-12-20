from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class UserBase(BaseModel):
    name: str | None = None
    curriculum: str | None = Field(None, description="'somaliland' or 'somalia_federal'")
    state: str | None = Field(None, description="'puntland', 'banaadir', etc.")
    grade: int | None = Field(None, ge=1, le=12, description="Student grade 1 - 12")
    age: int | None = Field(None, ge=18, le=99, description="Student age 18 - 99")
    language: str = Field(default="en", description="Primary UI language: 'en' or 'so'")


class UserUpdate(BaseModel):
    name: str | None = Field(None, min_length=2, max_length=120)
    curriculum: str | None = None
    state: str | None = None
    grade: int | None = Field(None, ge=1, le=12)
    age: int | None = Field(None, ge=18, le=99)
    language: str | None = None


class OnboardingCompleteRequest(BaseModel):
    curriculum: str = Field(..., pattern="^(somaliland|somalia_federal)$")
    state: str | None = Field(None, max_length=50)
    grade: int = Field(..., ge=1, le=12)
    age: int = Field(..., ge=18, le=99)
    accepted_terms: bool = Field(..., description="Must be true to complete onboarding")


class UserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    phone: str | None = None
    email: str | None = None
    name: str | None = None
    auth_provider: str = "phone"
    curriculum: str | None = None
    state: str | None = None
    grade: int | None = None
    age: int | None = None
    accepted_terms: bool = False
    language: str = "en"
    created_at: datetime
