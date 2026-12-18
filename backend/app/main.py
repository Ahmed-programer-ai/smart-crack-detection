from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from app.api.v1.router import api_router
from app.core.config import settings
from app.database.sqlite_db import inspection_db
from app.services.detector_service import detector_service


@asynccontextmanager
async def lifespan(_: FastAPI):
    Path(settings.ANNOTATED_DIR).mkdir(parents=True, exist_ok=True)
    Path(settings.ORIGINAL_DIR).mkdir(parents=True, exist_ok=True)
    inspection_db.init_db()
    detector_service.load()
    yield


app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    description="واجهة برمجية (REST API) لاكتشاف الشروخ في المباني وتحليلها باستخدام ONNX Runtime وFastAPI.",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

Path(settings.STORAGE_DIR).mkdir(parents=True, exist_ok=True)
app.mount("/media", StaticFiles(directory=settings.STORAGE_DIR), name="media")

app.include_router(api_router, prefix=settings.API_V1_PREFIX)


@app.get("/", tags=["Root"])
async def root():
    return {
        "app": settings.APP_NAME,
        "version": settings.APP_VERSION,
        "docs": "/docs",
        "health": f"{settings.API_V1_PREFIX}/health",
    }
