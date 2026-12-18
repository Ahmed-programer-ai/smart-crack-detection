from dataclasses import dataclass
from pathlib import Path
from typing import Dict, List, Optional, Tuple
import ast

import cv2
import numpy as np
import onnxruntime as ort

from app.core.config import settings


@dataclass
class RawDetection:
    class_id: int
    class_name: str
    confidence: float
    box_xyxy: Tuple[int, int, int, int]
    mask: np.ndarray
    mask_area_pixels: int
    orientation_hint: str


def _sigmoid(x: np.ndarray) -> np.ndarray:
    x_clipped = np.clip(x, -60.0, 60.0)
    return 1.0 / (1.0 + np.exp(-x_clipped))


def _letterbox(
    img: np.ndarray,
    new_shape: Tuple[int, int] = (640, 640),
    color: Tuple[int, int, int] = (114, 114, 114),
) -> Tuple[np.ndarray, float, Tuple[float, float]]:
    shape = img.shape[:2]  # (h, w)
    ratio = min(new_shape[0] / shape[0], new_shape[1] / shape[1])
    new_unpad = (int(round(shape[1] * ratio)), int(round(shape[0] * ratio)))
    dw = (new_shape[1] - new_unpad[0]) / 2.0
    dh = (new_shape[0] - new_unpad[1]) / 2.0

    if shape[::-1] != new_unpad:
        img = cv2.resize(img, new_unpad, interpolation=cv2.INTER_LINEAR)

    top = int(round(dh - 0.1))
    bottom = int(round(dh + 0.1))
    left = int(round(dw - 0.1))
    right = int(round(dw + 0.1))

    padded = cv2.copyMakeBorder(
        img, top, bottom, left, right, cv2.BORDER_CONSTANT, value=color
    )
    return padded, ratio, (dw, dh)


def _estimate_orientation_hint(mask: np.ndarray) -> str:
    """حساب اتجاه هندسي تقريبي من قناع التجزئة فقط (ليس تصنيفًا لنوع الشرخ)."""
    ys, xs = np.where(mask > 0)
    if len(xs) < 10:
        return "غير محدد (مساحة صغيرة)"

    coords = np.column_stack((xs, ys)).astype(np.float32)
    mean = coords.mean(axis=0)
    centered = coords - mean
    cov = np.cov(centered, rowvar=False)
    eigenvalues, eigenvectors = np.linalg.eigh(cov)

    major_idx = int(np.argmax(eigenvalues))
    minor_idx = 1 - major_idx
    major_val = max(float(eigenvalues[major_idx]), 1e-6)
    minor_val = max(float(eigenvalues[minor_idx]), 0.0)

    # إذا كان التشتت متقاربًا في الاتجاهين فهو متشعب أو غير خطي
    if minor_val / major_val > 0.45:
        return "متشعب أو شبكي الاتجاه"

    vx, vy = eigenvectors[:, major_idx]
    angle_deg = abs(float(np.degrees(np.arctan2(vy, vx))))
    if angle_deg > 90.0:
        angle_deg = 180.0 - angle_deg

    if angle_deg <= 22.5:
        return "أفقي تقريبًا"
    if angle_deg >= 67.5:
        return "رأسي تقريبًا"
    return "مائل"


class CrackDetectorService:
    """خدمة تشغيل نموذج crack_seg.onnx عبر ONNX Runtime."""

    def __init__(self, model_path: Optional[str] = None) -> None:
        self.model_path = Path(model_path or settings.MODEL_PATH)
        self.session: Optional[ort.InferenceSession] = None
        self.input_name: str = "images"
        self.input_shape: List[int] = [1, 3, settings.INPUT_SIZE, settings.INPUT_SIZE]
        self.class_names: Dict[int, str] = {0: "crack"}
        self.model_task: str = "segment"
        self.model_description: str = "Ultralytics YOLO26n-seg"

    def load(self) -> None:
        if not self.model_path.exists():
            raise FileNotFoundError(f"ملف النموذج غير موجود في المسار: {self.model_path}")

        self.session = ort.InferenceSession(
            str(self.model_path),
            providers=["CPUExecutionProvider"],
        )
        inp = self.session.get_inputs()[0]
        self.input_name = inp.name
        self.input_shape = [
            int(d) if isinstance(d, int) else settings.INPUT_SIZE for d in inp.shape
        ]

        meta = self.session.get_modelmeta().custom_metadata_map or {}
        if "task" in meta:
            self.model_task = meta["task"]
        if "description" in meta:
            self.model_description = meta["description"]
        if "names" in meta:
            try:
                parsed = ast.literal_eval(meta["names"])
                if isinstance(parsed, dict):
                    self.class_names = {int(k): str(v) for k, v in parsed.items()}
            except (ValueError, SyntaxError):
                pass

    @property
    def is_loaded(self) -> bool:
        return self.session is not None

    def predict(
        self,
        image_bgr: np.ndarray,
        conf_threshold: Optional[float] = None,
        iou_threshold: Optional[float] = None,
    ) -> List[RawDetection]:
        if self.session is None:
            self.load()
        assert self.session is not None

        conf_th = conf_threshold if conf_threshold is not None else settings.CONFIDENCE_THRESHOLD
        iou_th = iou_threshold if iou_threshold is not None else settings.IOU_THRESHOLD

        orig_h, orig_w = image_bgr.shape[:2]
        target_h = self.input_shape[2]
        target_w = self.input_shape[3]

        padded, ratio, (dw, dh) = _letterbox(image_bgr, new_shape=(target_h, target_w))
        rgb = cv2.cvtColor(padded, cv2.COLOR_BGR2RGB)
        blob = (rgb.astype(np.float32) / 255.0).transpose(2, 0, 1)
        blob = np.expand_dims(blob, axis=0)

        outputs = self.session.run(None, {self.input_name: blob})
        out0 = outputs[0][0]  # (37, 8400)
        out1 = outputs[1][0]  # (32, 160, 160)

        preds = out0.T  # (8400, 37)
        num_classes = len(self.class_names)
        boxes_cxcywh = preds[:, :4]
        class_scores = preds[:, 4 : 4 + num_classes]
        mask_coeffs = preds[:, 4 + num_classes :]

        class_ids = np.argmax(class_scores, axis=1)
        confidences = class_scores[np.arange(len(class_scores)), class_ids]

        keep_mask = confidences >= conf_th
        if not np.any(keep_mask):
            return []

        boxes_cxcywh = boxes_cxcywh[keep_mask]
        confidences = confidences[keep_mask]
        class_ids = class_ids[keep_mask]
        mask_coeffs = mask_coeffs[keep_mask]

        # تحويل إلى xywh لخوارزمية NMS في OpenCV
        x1_lb = boxes_cxcywh[:, 0] - boxes_cxcywh[:, 2] / 2.0
        y1_lb = boxes_cxcywh[:, 1] - boxes_cxcywh[:, 3] / 2.0
        w_lb = boxes_cxcywh[:, 2]
        h_lb = boxes_cxcywh[:, 3]

        nms_boxes = np.column_stack((x1_lb, y1_lb, w_lb, h_lb)).tolist()
        indices = cv2.dnn.NMSBoxes(
            bboxes=nms_boxes,
            scores=confidences.tolist(),
            score_threshold=float(conf_th),
            nms_threshold=float(iou_th),
        )
        if len(indices) == 0:
            return []

        kept_indices = [int(i) for i in np.array(indices).flatten()]

        # إعادة بناء أقنعة التجزئة من المعاملات والأقنعة الأولية
        proto_c, proto_h, proto_w = out1.shape
        protos_flat = out1.reshape(proto_c, -1)  # (32, 160*160)

        results: List[RawDetection] = []
        for idx in kept_indices:
            cx, cy, bw, bh = boxes_cxcywh[idx]
            bx1_lb = cx - bw / 2.0
            by1_lb = cy - bh / 2.0
            bx2_lb = cx + bw / 2.0
            by2_lb = cy + bh / 2.0

            # تحويل إحداثيات الصندوق من فضاء Letterbox إلى أبعاد الصورة الأصلية
            ox1 = int(np.clip(round((bx1_lb - dw) / ratio), 0, orig_w))
            oy1 = int(np.clip(round((by1_lb - dh) / ratio), 0, orig_h))
            ox2 = int(np.clip(round((bx2_lb - dw) / ratio), 0, orig_w))
            oy2 = int(np.clip(round((by2_lb - dh) / ratio), 0, orig_h))

            if ox2 <= ox1 or oy2 <= oy1:
                continue

            # ضرب معاملات القناع في الأقنعة الأولية
            raw_mask = mask_coeffs[idx] @ protos_flat  # (160*160,)
            prob_mask_160 = _sigmoid(raw_mask.reshape(proto_h, proto_w))

            # تكبير القناع إلى 640x640 ثم إزالة حواف Letterbox وإعادته للأبعاد الأصلية
            prob_mask_640 = cv2.resize(
                prob_mask_160, (target_w, target_h), interpolation=cv2.INTER_LINEAR
            )
            pad_top = int(round(dh - 0.1))
            pad_left = int(round(dw - 0.1))
            unpad_w = max(1, int(round(orig_w * ratio)))
            unpad_h = max(1, int(round(orig_h * ratio)))

            cropped_lb = prob_mask_640[
                pad_top : pad_top + unpad_h, pad_left : pad_left + unpad_w
            ]
            if cropped_lb.size == 0:
                continue

            full_prob = cv2.resize(
                cropped_lb, (orig_w, orig_h), interpolation=cv2.INTER_LINEAR
            )
            binary_mask = (full_prob >= 0.5).astype(np.uint8)

            # حصر القناع داخل الصندوق المحيط
            box_clipped_mask = np.zeros((orig_h, orig_w), dtype=np.uint8)
            box_clipped_mask[oy1:oy2, ox1:ox2] = binary_mask[oy1:oy2, ox1:ox2]

            area_px = int(np.sum(box_clipped_mask > 0))
            if area_px < 10:
                continue
            orientation = _estimate_orientation_hint(box_clipped_mask)
            cls_id = int(class_ids[idx])

            results.append(
                RawDetection(
                    class_id=cls_id,
                    class_name=self.class_names.get(cls_id, "crack"),
                    confidence=round(float(confidences[idx]), 4),
                    box_xyxy=(ox1, oy1, ox2, oy2),
                    mask=box_clipped_mask,
                    mask_area_pixels=area_px,
                    orientation_hint=orientation,
                )
            )

        results.sort(key=lambda d: d.confidence, reverse=True)
        return results


detector_service = CrackDetectorService()
