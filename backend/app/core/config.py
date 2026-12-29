import urllib.parse
from functools import lru_cache
from pathlib import Path

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict

_ROOT_ENV = Path(__file__).resolve().parents[3] / ".env"
_DEFAULT_INSECURE_SECRET = "change-me-in-production-super-secret-key-32-chars-min"


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=(_ROOT_ENV, ".env"),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # Application
    APP_NAME: str = "Aqoonle"
    APP_ENV: str = "development"
    API_BASE_URL: str = "https://aqoonle.onrender.com"
    DEBUG: bool = False
    API_V1_PREFIX: str = "/v1"
    SECRET_KEY: str = Field(default=_DEFAULT_INSECURE_SECRET)
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24 * 30  # 30 days
    ALLOWED_ORIGINS: str = "*"

    # Hostinger MySQL Database
    DB_HOST: str | None = None
    DB_PORT: int = 3306
    DB_NAME: str | None = None
    DB_USER: str | None = None
    DB_PASSWORD: str | None = None
    DB_POOL_SIZE: int = 3
    DB_MAX_OVERFLOW: int = 3
    DB_POOL_RECYCLE: int = 45
    DB_POOL_TIMEOUT: int = 15

    # Google Gemini API
    GEMINI_API_KEY: str | None = None
    GEMINI_CHAT_MODEL: str = "gemini-3.5-flash-lite"
    GEMINI_PRO_MODEL: str = "gemini-3.5-flash-lite"
    GEMINI_VISION_MODEL: str = "gemini-2.5-pro"
    GEMINI_EMBED_MODEL: str = "text-embedding-004"
    GEMINI_FREE_TRIAL_KEYS: str = ""
    FREE_TRIAL_DAILY_LIMIT: int = 5

    # Telegram Admin Billing Bot & Support
    TELEGRAM_BOT_TOKEN: str | None = None
    TELEGRAM_ADMIN_CHAT_ID: str | None = None
    TELEGRAM_WEBHOOK_SECRET: str | None = None
    SUPPORT_WHATSAPP_NUMBER: str = "+252637930329"
    SLSH_RATE: int = 14000

    # SMS Auto-Pay Verification
    SMS_WEBHOOK_SECRET: str | None = None
    AUTO_PAY_ENABLED: bool = True
    AUTO_PAY_DRY_RUN: bool = True
    AUTO_PAY_MAX_USD: float = 6.50
    AUTO_PAY_WINDOW_MINUTES: int = 120

    # Qdrant Cloud
    QDRANT_URL: str | None = None
    QDRANT_API_KEY: str | None = None

    # Cloudflare R2
    R2_ACCOUNT_ID: str | None = None
    R2_ACCESS_KEY_ID: str | None = None
    R2_SECRET_ACCESS_KEY: str | None = None
    R2_BUCKET: str | None = None
    R2_PUBLIC_BASE_URL: str | None = None

    # Google Sign-In (direct ID token verification, no Firebase)
    GOOGLE_CLIENT_ID: str | None = None

    # WhatsApp Bot Verification (Meta Cloud API)
    WHATSAPP_BOT_NUMBER: str | None = None
    WHATSAPP_PHONE_NUMBER_ID: str | None = None
    WHATSAPP_API_TOKEN: str | None = None
    WHATSAPP_VERIFY_TOKEN: str | None = "aqoonle_verify_token_webhook"
    WHATSAPP_APP_SECRET: str | None = None

    # Redis (Optional)
    REDIS_URL: str | None = None

    @property
    def is_production(self) -> bool:
        return self.APP_ENV.lower() == "production"

    @property
    def free_trial_api_keys(self) -> list[str]:
        return [k.strip() for k in self.GEMINI_FREE_TRIAL_KEYS.split(",") if k.strip()]

    @property
    def cors_origins(self) -> list[str]:
        raw = self.ALLOWED_ORIGINS.strip()
        if not raw or raw == "*":
            return ["*"]
        return [origin.strip() for origin in raw.split(",") if origin.strip()]

    def validate_startup(self) -> None:
        """Fail fast in production when critical secrets are missing or insecure."""
        if self.is_production:
            if not self.SECRET_KEY or self.SECRET_KEY == _DEFAULT_INSECURE_SECRET or len(self.SECRET_KEY) < 32:
                raise RuntimeError(
                    "SECRET_KEY must be set to a random 32+ character string in production."
                )
            if not all([self.DB_HOST, self.DB_NAME, self.DB_USER, self.DB_PASSWORD]):
                raise RuntimeError(
                    "DB_HOST, DB_NAME, DB_USER, and DB_PASSWORD must be configured in production."
                )

    @property
    def database_url_async(self) -> str | None:
        if not all([self.DB_HOST, self.DB_NAME, self.DB_USER]):
            return None
        password = urllib.parse.quote_plus(self.DB_PASSWORD or "")
        user = urllib.parse.quote_plus(self.DB_USER or "")
        return (
            f"mysql+aiomysql://{user}:{password}@"
            f"{self.DB_HOST}:{self.DB_PORT}/{self.DB_NAME}?charset=utf8mb4"
        )

    @property
    def database_url_sync(self) -> str | None:
        if not all([self.DB_HOST, self.DB_NAME, self.DB_USER]):
            return None
        password = urllib.parse.quote_plus(self.DB_PASSWORD or "")
        user = urllib.parse.quote_plus(self.DB_USER or "")
        return (
            f"mysql+pymysql://{user}:{password}@"
            f"{self.DB_HOST}:{self.DB_PORT}/{self.DB_NAME}?charset=utf8mb4"
        )


@lru_cache
def get_settings() -> Settings:
    return Settings()
