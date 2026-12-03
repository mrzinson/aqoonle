from functools import lru_cache
from pathlib import Path

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict

_ROOT_ENV = Path(__file__).resolve().parents[3] / ".env"


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=(_ROOT_ENV, ".env"),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # Application
    APP_NAME: str = "Aqoonle"
    APP_ENV: str = "development"
    DEBUG: bool = False
    API_V1_PREFIX: str = "/v1"
    SECRET_KEY: str = Field(default="change-me-in-production-super-secret-key-32-chars-min")
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24 * 30  # 30 days

    # Hostinger MySQL Database
    DB_HOST: str | None = None
    DB_PORT: int = 3306
    DB_NAME: str | None = None
    DB_USER: str | None = None
    DB_PASSWORD: str | None = None
    DB_POOL_SIZE: int = 5
    DB_MAX_OVERFLOW: int = 5
    DB_POOL_RECYCLE: int = 300
    DB_POOL_TIMEOUT: int = 20

    # Google Gemini API
    GEMINI_API_KEY: str | None = None
    GEMINI_CHAT_MODEL: str = "gemini-2.5-flash"
    GEMINI_EMBED_MODEL: str = "text-embedding-004"

    # Qdrant Cloud
    QDRANT_URL: str | None = None
    QDRANT_API_KEY: str | None = None

    # Cloudflare R2
    R2_ACCOUNT_ID: str | None = None
    R2_ACCESS_KEY_ID: str | None = None
    R2_SECRET_ACCESS_KEY: str | None = None
    R2_BUCKET: str | None = None
    R2_PUBLIC_BASE_URL: str | None = None

    # WhatsApp Bot Verification
    WHATSAPP_BOT_NUMBER: str | None = None
    WHATSAPP_API_TOKEN: str | None = None
    WHATSAPP_VERIFY_TOKEN: str | None = "aqoonle_verify_token_webhook"

    # Firebase Authentication
    FIREBASE_PROJECT_ID: str | None = None
    FIREBASE_SERVICE_ACCOUNT_PATH: str | None = None

    # Redis (Optional)
    REDIS_URL: str | None = None

    @property
    def is_production(self) -> bool:
        return self.APP_ENV.lower() == "production"

    @property
    def database_url_async(self) -> str | None:
        if not all([self.DB_HOST, self.DB_NAME, self.DB_USER]):
            return None
        password = self.DB_PASSWORD or ""
        return (
            f"mysql+aiomysql://{self.DB_USER}:{password}@"
            f"{self.DB_HOST}:{self.DB_PORT}/{self.DB_NAME}?charset=utf8mb4"
        )

    @property
    def database_url_sync(self) -> str | None:
        if not all([self.DB_HOST, self.DB_NAME, self.DB_USER]):
            return None
        password = self.DB_PASSWORD or ""
        return (
            f"mysql+pymysql://{self.DB_USER}:{password}@"
            f"{self.DB_HOST}:{self.DB_PORT}/{self.DB_NAME}?charset=utf8mb4"
        )


@lru_cache
def get_settings() -> Settings:
    return Settings()
