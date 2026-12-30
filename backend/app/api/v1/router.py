from fastapi import APIRouter

from app.api.v1.ai_exams import router as ai_exams_router
from app.api.v1.auth import router as auth_router
from app.api.v1.billing import router as billing_router
from app.api.v1.catalog import router as catalog_router
from app.api.v1.chat import router as chat_router
from app.api.v1.curriculum import router as curriculum_router
from app.api.v1.founder import router as founder_router
from app.api.v1.health import router as health_router
from app.api.v1.study_coach import router as study_coach_router
from app.api.v1.support import router as support_router

api_router = APIRouter()

api_router.include_router(health_router)
api_router.include_router(auth_router)
api_router.include_router(billing_router)
api_router.include_router(catalog_router)
api_router.include_router(ai_exams_router)
api_router.include_router(curriculum_router)
api_router.include_router(chat_router)
api_router.include_router(study_coach_router)
api_router.include_router(founder_router)
api_router.include_router(support_router)
