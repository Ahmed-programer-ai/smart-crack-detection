from typing import List, Tuple
import cv2
import numpy as np
from fastapi import HTTPException, UploadFile, status

from app.core.config import settings


async def validate_and_decode_image(file: UploadFile) -> Tuple[np.ndarray, bytes, str]:
    """التحقق من نوع الصورة وحجمها وفك ترميزها باستخدام OpenCV."""
    if not file.content_type or file.content_type.lower() not in settings.ALLOWED_CONTENT_TYPES:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="نوع الملف غير مدعوم. يرجى رفع صورة بصيغة JPEG أو PNG أو WEBP.",
        )

    raw_bytes = await file.read()
    if not raw_bytes:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="الملف المرفوع فارغ.",
        )

    max_bytes = settings.MAX_IMAGE_SIZE_MB * 1024 * 1024
    if len(raw_bytes) > max_bytes:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail=f"حجم الصورة يتجاوز الحد المسموح ({settings.MAX_IMAGE_SIZE_MB} ميجابايت).",
        )

    np_arr = np.frombuffer(raw_bytes, dtype=np.uint8)
    image = cv2.imdecode(np_arr, cv2.IMREAD_COLOR)
    if image is None or image.size == 0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="تعذر قراءة الصورة. تأكد من أن الملف صورة صالحة غير تالفة.",
        )

    ext = ".jpg"
    if file.content_type.lower() == "image/png":
        ext = ".png"
    elif file.content_type.lower() == "image/webp":
        ext = ".webp"

    return image, raw_bytes, ext


def draw_detections_on_image(
    image: np.ndarray,
    boxes: List[Tuple[int, int, int, int]],
    scores: List[float],
    masks: List[np.ndarray],
) -> np.ndarray:
    """رسم أقنعة التجزئة والصناديق المحيطة ودرجة الثقة على نسخة من الصورة."""
    annotated = image.copy()
    overlay = image.copy()

    # لون أحمر/برتقالي واضح للشروخ مع شفافية
    mask_color = (0, 60, 255)  # BGR
    box_color = (0, 215, 255)  # BGR أصفر ذهبي للتباين

    for mask in masks:
        if mask is not None and mask.shape[:2] == annotated.shape[:2]:
            overlay[mask > 0] = mask_color

    cv2.addWeighted(overlay, 0.45, annotated, 0.55, 0, annotated)

    for idx, (box, score) in enumerate(zip(boxes, scores), start=1):
        x1, y1, x2, y2 = box
        thickness = max(2, int(round(min(image.shape[:2]) / 300)))
        cv2.rectangle(annotated, (x1, y1), (x2, y2), box_color, thickness)

        label = f"crack #{idx} ({score * 100:.1f}%)"
        font_scale = max(0.5, min(image.shape[:2]) / 900.0)
        (tw, th), baseline = cv2.getTextSize(
            label, cv2.FONT_HERSHEY_SIMPLEX, font_scale, thickness
        )
        label_y = max(y1 - 8, th + 8)
        cv2.rectangle(
            annotated,
            (x1, label_y - th - baseline - 4),
            (x1 + tw + 8, label_y + 2),
            box_color,
            -1,
        )
        cv2.putText(
            annotated,
            label,
            (x1 + 4, label_y - 4),
            cv2.FONT_HERSHEY_SIMPLEX,
            font_scale,
            (20, 20, 20),
            max(1, thickness - 1),
            cv2.LINE_AA,
        )

    return annotated
