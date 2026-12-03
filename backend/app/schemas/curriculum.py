
from pydantic import BaseModel


class StateInfo(BaseModel):
    id: str
    name_so: str
    name_en: str


class CurriculumInfo(BaseModel):
    id: str  # "somaliland" or "somalia_federal"
    name_so: str
    name_en: str
    description: str
    has_states: bool
    states: list[StateInfo] | None = None
    grades: list[int]


class CurriculumsResponse(BaseModel):
    curriculums: list[CurriculumInfo]
