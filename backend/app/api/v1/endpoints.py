from datetime import datetime, timezone
from pathlib import Path
from typing import List, Optional
import uuid

import cv2
from fastapi import APIRouter, Depends, File, Form, Header, HTTPException, Request, UploadFile, status

from app.core.config import settings
from app.database.sqlite_db import inspection_db
from app.schemas.analysis import (
    AnalyzeResponse,
    BoundingBox,
    DeleteResponse,
    DetectionItem,
    HealthResponse,
    InspectionRecord,
)
from app.services.detector_service import detector_service
from app.services.research_service import build_engineering_guidance
from app.utils.image_utils import draw_detections_on_image, validate_and_decode_image

router = APIRouter()


def verify_api_key(x_api_key: Optional[str] = Header(default=None)) -> None:
    """التحقق من مفتاح API إذا كان مفعلاً في متغيرات البيئة."""
    if settings.API_KEY and x_api_key != settings.API_KEY:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="مفتاح الوصول (API Key) غير صالح أو مفقود.",
        )


def _build_media_url(request: Request, folder: str, filename: str) -> str:
    base = settings.PUBLIC_BASE_URL.rstrip("/") if settings.PUBLIC_BASE_URL else str(request.base_url).rstrip("/")
    return f"{base}/media/{folder}/{filename}"


def _delete_file_if_exists(url_or_name: Optional[str], folder_dir: str) -> None:
    if not url_or_name:
        return
    filename = Path(url_or_name).name
    target = Path(folder_dir) / filename
    if target.exists() and target.is_file():
        target.unlink()


@router.get("/health", response_model=HealthResponse, summary="فحص جاهزية الخادم والنموذج")
async def health_check() -> HealthResponse:
    return HealthResponse(
        status="ok" if detector_service.is_loaded else "initializing",
        model_loaded=detector_service.is_loaded,
        model_name=detector_service.model_description,
        model_task=detector_service.model_task,
        supported_classes=list(detector_service.class_names.values()),
        input_shape=detector_service.input_shape,
        version=settings.APP_VERSION,
    )


@router.post(
    "/analyze",
    response_model=AnalyzeResponse,
    dependencies=[Depends(verify_api_key)],
    summary="تحليل صورة لاكتشاف الشروخ",
)
async def analyze_image(
    request: Request,
    file: UploadFile = File(..., description="صورة الحائط أو المبنى (JPEG/PNG/WEBP)"),
    save_result: bool = Form(True, description="حفظ نتيجة الفحص في السجل"),
    save_original: bool = Form(False, description="حفظ الصورة الأصلية على الخادم"),
    conf_threshold: Optional[float] = Form(None, description="عتبة الثقة بين 0.05 و 0.95"),
) -> AnalyzeResponse:
    if conf_threshold is not None and not (0.05 <= conf_threshold <= 0.95):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="عتبة الثقة يجب أن تكون بين 0.05 و 0.95.",
        )

    image_bgr, raw_bytes, ext = await validate_and_decode_image(file)
    orig_h, orig_w = image_bgr.shape[:2]

    raw_detections = detector_service.predict(image_bgr, conf_threshold=conf_threshold)

    inspection_id = str(uuid.uuid4())
    created_at = datetime.now(timezone.utc).isoformat()

    original_image_url: Optional[str] = None
    if save_result and save_original:
        Path(settings.ORIGINAL_DIR).mkdir(parents=True, exist_ok=True)
        orig_filename = f"{inspection_id}{ext}"
        (Path(settings.ORIGINAL_DIR) / orig_filename).write_bytes(raw_bytes)
        original_image_url = _build_media_url(request, "originals", orig_filename)

    if not raw_detections:
        safety_notice = (
            "تنبيه مهم: عدم اكتشاف شرخ في هذه الصورة لا يعني ضمان السلامة الإنشائية للمبنى؛ "
            "فقد توجد عيوب داخلية أو شروخ دقيقة خارج نطاق الكاميرا تتطلب معاينة مهندس مختص."
        )
        response = AnalyzeResponse(
            success=True,
            inspection_id=inspection_id if save_result else None,
            created_at=created_at,
            crack_detected=False,
            crack_count=0,
            message_ar="لم يتم اكتشاف أي شروخ في الصورة.",
            safety_notice_ar=safety_notice,
            image_width=orig_w,
            image_height=orig_h,
            detections=[],
            annotated_image=None,
            original_image=original_image_url,
            analysis=None,
        )
        if save_result:
            inspection_db.save_inspection(
                InspectionRecord(
                    inspection_id=inspection_id,
                    created_at=created_at,
                    crack_detected=False,
                    crack_count=0,
                    max_confidence=None,
                    detections=[],
                    annotated_image=None,
                    original_image=original_image_url,
                    analysis=None,
                )
            )
        return response

    detections: List[DetectionItem] = []
    boxes = []
    scores = []
    masks = []
    for det in raw_detections:
        x1, y1, x2, y2 = det.box_xyxy
        detections.append(
            DetectionItem(
                class_name=det.class_name,
                confidence=det.confidence,
                bounding_box=BoundingBox(
                    x=x1,
                    y=y1,
                    width=max(1, x2 - x1),
                    height=max(1, y2 - y1),
                ),
                mask_area_pixels=det.mask_area_pixels,
                orientation_hint=det.orientation_hint,
            )
        )
        boxes.append(det.box_xyxy)
        scores.append(det.confidence)
        masks.append(det.mask)

    annotated_bgr = draw_detections_on_image(image_bgr, boxes, scores, masks)
    Path(settings.ANNOTATED_DIR).mkdir(parents=True, exist_ok=True)
    annotated_filename = f"{inspection_id}.jpg"
    cv2.imwrite(str(Path(settings.ANNOTATED_DIR) / annotated_filename), annotated_bgr)
    annotated_image_url = _build_media_url(request, "annotated", annotated_filename)

    guidance = build_engineering_guidance(detections)
    max_conf = max(d.confidence for d in detections)

    if save_result:
        inspection_db.save_inspection(
            InspectionRecord(
                inspection_id=inspection_id,
                created_at=created_at,
                crack_detected=True,
                crack_count=len(detections),
                max_confidence=max_conf,
                detections=detections,
                annotated_image=annotated_image_url,
                original_image=original_image_url,
                analysis=guidance,
            )
        )

    return AnalyzeResponse(
        success=True,
        inspection_id=inspection_id if save_result else None,
        created_at=created_at,
        crack_detected=True,
        crack_count=len(detections),
        message_ar=f"تم اكتشاف {len(detections)} شرخ/شروخ محتملة في الصورة.",
        safety_notice_ar=guidance.safety_disclaimer_ar,
        image_width=orig_w,
        image_height=orig_h,
        detections=detections,
        annotated_image=annotated_image_url,
        original_image=original_image_url,
        analysis=guidance,
    )


@router.get(
    "/results",
    response_model=List[InspectionRecord],
    dependencies=[Depends(verify_api_key)],
    summary="قائمة تقارير الفحص المحفوظة",
)
async def list_results(limit: int = 50) -> List[InspectionRecord]:
    return inspection_db.list_inspections(limit=min(max(limit, 1), 100))


@router.get(
    "/results/{inspection_id}",
    response_model=InspectionRecord,
    dependencies=[Depends(verify_api_key)],
    summary="استرجاع تقرير فحص سابق",
)
async def get_result(inspection_id: str) -> InspectionRecord:
    record = inspection_db.get_inspection(inspection_id)
    if not record:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="لم يتم العثور على تقرير الفحص المطلوب.",
        )
    return record


@router.delete(
    "/results/{inspection_id}",
    response_model=DeleteResponse,
    dependencies=[Depends(verify_api_key)],
    summary="حذف تقرير فحص والصور المرتبطة به",
)
async def delete_result(inspection_id: str) -> DeleteResponse:
    deleted = inspection_db.delete_inspection(inspection_id)
    if not deleted:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="لم يتم العثور على التقرير المطلوب حذفه.",
        )
    _delete_file_if_exists(deleted.annotated_image, settings.ANNOTATED_DIR)
    _delete_file_if_exists(deleted.original_image, settings.ORIGINAL_DIR)
    return DeleteResponse(
        success=True,
        message_ar="تم حذف تقرير الفحص والصور المرتبطة به بنجاح.",
    )
