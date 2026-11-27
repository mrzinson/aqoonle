from typing import List, Optional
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
    states: Optional[List[StateInfo]] = None
    grades: List[int]


class CurriculumsResponse(BaseModel):
    curriculums: List[CurriculumInfo]
