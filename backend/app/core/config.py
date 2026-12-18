import os
from pathlib import Path
from typing import List
from pydantic import BaseModel, Field

BASE_DIR = Path(__file__).resolve().parent.parent.parent


def _load_dotenv_if_present() -> None:
    env_path = BASE_DIR / ".env"
    if not env_path.exists():
        return
    for raw_line in env_path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, _, value = line.partition("=")
        os.environ.setdefault(key.strip(), value.strip().strip('"').strip("'"))


_load_dotenv_if_present()


class Settings(BaseModel):
    APP_NAME: str = "نظام ذكي لاكتشاف الشروخ في المباني وتحليلها"
    APP_VERSION: str = "1.0.0"
    API_V1_PREFIX: str = "/api/v1"

    MODEL_PATH: str = Field(
        default_factory=lambda: os.getenv(
            "MODEL_PATH", str(BASE_DIR / "app" / "models" / "crack_seg.onnx")
        )
    )
    CONFIDENCE_THRESHOLD: float = Field(
        default_factory=lambda: float(os.getenv("CONFIDENCE_THRESHOLD", "0.25"))
    )
    IOU_THRESHOLD: float = Field(
        default_factory=lambda: float(os.getenv("IOU_THRESHOLD", "0.45"))
    )
    INPUT_SIZE: int = Field(
        default_factory=lambda: int(os.getenv("INPUT_SIZE", "640"))
    )

    MAX_IMAGE_SIZE_MB: int = Field(
        default_factory=lambda: int(os.getenv("MAX_IMAGE_SIZE_MB", "10"))
    )
    ALLOWED_CONTENT_TYPES: List[str] = [
        "image/jpeg",
        "image/jpg",
        "image/png",
        "image/webp",
    ]
    STORAGE_DIR: str = Field(
        default_factory=lambda: os.getenv("STORAGE_DIR", str(BASE_DIR / "storage"))
    )
    ANNOTATED_DIR: str = Field(
        default_factory=lambda: os.getenv(
            "ANNOTATED_DIR", str(BASE_DIR / "storage" / "annotated")
        )
    )
    ORIGINAL_DIR: str = Field(
        default_factory=lambda: os.getenv(
            "ORIGINAL_DIR", str(BASE_DIR / "storage" / "originals")
        )
    )
    DATABASE_PATH: str = Field(
        default_factory=lambda: os.getenv(
            "DATABASE_PATH", str(BASE_DIR / "storage" / "crack_inspections.db")
        )
    )

    API_KEY: str = Field(default_factory=lambda: os.getenv("API_KEY", ""))
    PUBLIC_BASE_URL: str = Field(
        default_factory=lambda: os.getenv("PUBLIC_BASE_URL", "")
    )
    SEARCH_API_KEY: str = Field(
        default_factory=lambda: os.getenv("SEARCH_API_KEY", "")
    )
    SEARCH_ENGINE_ID: str = Field(
        default_factory=lambda: os.getenv("SEARCH_ENGINE_ID", "")
    )


settings = Settings()
