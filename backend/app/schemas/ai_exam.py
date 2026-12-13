from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class AiExamGenerateRequest(BaseModel):
    subject: str = Field(..., min_length=2, max_length=100)
    topic: str | None = Field(default=None, max_length=200)
    difficulty: str = Field(default="medium", pattern="^(easy|medium|hard)$")
    question_format: str = Field(
        default="mixed", pattern="^(mcq|true_false|short_answer|mixed)$"
    )
    question_count: int = Field(default=10, ge=5, le=20)
    duration_minutes: int = Field(default=10, ge=3, le=60)
    language: str = Field(default="so", pattern="^(so|en)$")


class AiExamQuestionOut(BaseModel):
    number: int
    type: str  # mcq, true_false, short_answer
    question: str
    options: list[str] = Field(default_factory=list)
    source_label: str = "AI"


class AiExamSessionResponse(BaseModel):
    id: int
    subject: str
    topic: str | None = None
    difficulty: str
    question_format: str
    source_mode: str
    duration_minutes: int
    question_count: int
    questions: list[AiExamQuestionOut]


class AiExamSubmitRequest(BaseModel):
    answers: dict[str, str] = Field(default_factory=dict)
    time_spent_seconds: int = Field(default=0, ge=0)


class AiExamGradedItem(BaseModel):
    number: int
    type: str
    question: str
    options: list[str] = Field(default_factory=list)
    student_answer: str
    correct_answer: str
    is_correct: bool
    score: float
    max_score: float
    green_pen_correction: str
    explanation: str


class AiExamResultResponse(BaseModel):
    id: int
    subject: str
    topic: str | None = None
    difficulty: str
    source_mode: str
    score: float
    max_score: float
    percent: int
    letter_grade: str
    remark: str
    status: str
    items: list[AiExamGradedItem]
    created_at: datetime
    finished_at: datetime | None = None


class AiExamHistoryItem(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    subject: str
    topic: str | None = None
    difficulty: str
    question_count: int
    percent: int
    letter_grade: str | None = None
    status: str
    created_at: datetime
