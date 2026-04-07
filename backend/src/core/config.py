from pydantic import SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # 앱
    app_name: str = "FeedLens API"
    debug: bool = False

    # DB (Neon PostgreSQL)
    database_url: SecretStr

    # Auth (Clerk)
    clerk_secret_key: SecretStr

    # AI
    anthropic_api_key: SecretStr
    openai_api_key: SecretStr | None = None

    # Redis (arq 백그라운드 잡)
    redis_url: str = "redis://localhost:6379"

    # 암호화 (access_token 등)
    encryption_key: SecretStr

    # Cloudflare R2 (선택)
    r2_account_id: SecretStr | None = None
    r2_access_key_id: SecretStr | None = None
    r2_secret_access_key: SecretStr | None = None
    r2_bucket_name: str = "feedlens-storage"

    # YouTube API
    youtube_api_key: SecretStr | None = None


settings = Settings()  # type: ignore[call-arg]
