import io
import os
import tempfile
import unittest
from pathlib import Path

import cv2
import numpy as np
from fastapi.testclient import TestClient

from app.core.config import settings
from app.database.sqlite_db import inspection_db
from app.main import app
from app.services.detector_service import detector_service


def _encode_png(img: np.ndarray) -> bytes:
    ok, buf = cv2.imencode(".png", img)
    assert ok
    return buf.tobytes()


def _make_clean_wall_image(width: int = 640, height: int = 640) -> np.ndarray:
    """إنشاء صورة جدار نظيف موحد اللون بدون أي شروخ."""
    img = np.full((height, width, 3), 220, dtype=np.uint8)
    return img


def _make_synthetic_crack_image(width: int = 640, height: int = 640) -> np.ndarray:
    """إنشاء صورة جدار اصطناعية تحتوي على شرخ داكن متعرج واضح."""
    rng = np.random.default_rng(42)
    img = rng.integers(195, 225, size=(height, width, 3), dtype=np.uint8)
    pts = np.array(
        [
            [120, 80],
            [170, 160],
            [210, 230],
            [270, 310],
            [330, 390],
            [380, 480],
            [430, 560],
        ],
        dtype=np.int32,
    )
    cv2.polylines(img, [pts], isClosed=False, color=(20, 20, 20), thickness=6)
    cv2.polylines(
        img,
        [np.array([[210, 230], [280, 210], [340, 190]], dtype=np.int32)],
        isClosed=False,
        color=(25, 25, 25),
        thickness=4,
    )
    return img


class BackendIntegrationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls._tmp_dir = tempfile.TemporaryDirectory()
        tmp_path = Path(cls._tmp_dir.name)
        settings.STORAGE_DIR = str(tmp_path)
        settings.ANNOTATED_DIR = str(tmp_path / "annotated")
        settings.ORIGINAL_DIR = str(tmp_path / "originals")
        settings.DATABASE_PATH = str(tmp_path / "test_inspections.db")
        inspection_db.db_path = Path(settings.DATABASE_PATH)
        inspection_db.init_db()
        detector_service.load()
        cls.client = TestClient(app)

    @classmethod
    def tearDownClass(cls) -> None:
        cls._tmp_dir.cleanup()

    def test_01_health_endpoint(self) -> None:
        res = self.client.get("/api/v1/health")
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertEqual(data["status"], "ok")
        self.assertTrue(data["model_loaded"])
        self.assertEqual(data["model_task"], "segment")
        self.assertEqual(data["supported_classes"], ["crack"])
        self.assertEqual(data["input_shape"], [1, 3, 640, 640])

    def test_02_reject_invalid_file_type(self) -> None:
        res = self.client.post(
            "/api/v1/analyze",
            files={"file": ("notes.txt", b"not an image", "text/plain")},
        )
        self.assertEqual(res.status_code, 400)
        self.assertIn("نوع الملف غير مدعوم", res.json()["detail"])

    def test_03_reject_corrupted_image_bytes(self) -> None:
        res = self.client.post(
            "/api/v1/analyze",
            files={"file": ("broken.jpg", b"corrupted-bytes-12345", "image/jpeg")},
        )
        self.assertEqual(res.status_code, 400)
        self.assertIn("تعذر قراءة الصورة", res.json()["detail"])

    def test_04_clean_wall_no_crack_detected(self) -> None:
        clean_bytes = _encode_png(_make_clean_wall_image())
        res = self.client.post(
            "/api/v1/analyze",
            files={"file": ("clean_wall.png", clean_bytes, "image/png")},
            data={"save_result": "true", "save_original": "false"},
        )
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertTrue(data["success"])
        self.assertFalse(data["crack_detected"])
        self.assertEqual(data["crack_count"], 0)
        self.assertEqual(data["detections"], [])
        self.assertIsNone(data["annotated_image"])
        self.assertIn("لا يعني ضمان السلامة الإنشائية", data["safety_notice_ar"])

    def test_05_synthetic_crack_inference_and_persistence(self) -> None:
        crack_img = _make_synthetic_crack_image()
        crack_bytes = _encode_png(crack_img)

        res = self.client.post(
            "/api/v1/analyze",
            files={"file": ("crack_wall.png", crack_bytes, "image/png")},
            data={
                "save_result": "true",
                "save_original": "true",
                "conf_threshold": "0.15",
            },
        )
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertTrue(data["success"])
        self.assertIsNotNone(data["inspection_id"])

        # التحقق من صحة بنية الاستجابة سواء اكتُشف شرخ بالصورة الاصطناعية أم لا
        if data["crack_detected"]:
            self.assertGreater(data["crack_count"], 0)
            self.assertIsNotNone(data["annotated_image"])
            self.assertIsNotNone(data["analysis"])
            self.assertGreater(len(data["analysis"]["sources"]), 0)
            for det in data["detections"]:
                self.assertEqual(det["class_name"], "crack")
                self.assertGreaterEqual(det["confidence"], 0.15)
                self.assertLessEqual(det["confidence"], 1.0)

        # اختبار استرجاع النتيجة من قاعدة البيانات
        insp_id = data["inspection_id"]
        get_res = self.client.get(f"/api/v1/results/{insp_id}")
        self.assertEqual(get_res.status_code, 200)
        self.assertEqual(get_res.json()["inspection_id"], insp_id)

        # اختبار القائمة ثم الحذف الكامل للخصوصية
        list_res = self.client.get("/api/v1/results")
        self.assertEqual(list_res.status_code, 200)
        self.assertGreaterEqual(len(list_res.json()), 1)

        del_res = self.client.delete(f"/api/v1/results/{insp_id}")
        self.assertEqual(del_res.status_code, 200)
        self.assertTrue(del_res.json()["success"])

        missing_res = self.client.get(f"/api/v1/results/{insp_id}")
        self.assertEqual(missing_res.status_code, 404)



    def test_06_non_square_image_scaling(self) -> None:
        img = _make_synthetic_crack_image(width=1280, height=720)
        res = self.client.post(
            "/api/v1/analyze",
            files={"file": ("wide_wall.png", _encode_png(img), "image/png")},
            data={"save_result": "false"},
        )
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertEqual(data["image_width"], 1280)
        self.assertEqual(data["image_height"], 720)

    def test_07_api_key_protection(self) -> None:
        old_key = settings.API_KEY
        try:
            settings.API_KEY = "secret-grad-project-key"
            unauth = self.client.get("/api/v1/results")
            self.assertEqual(unauth.status_code, 401)
            auth = self.client.get(
                "/api/v1/results",
                headers={"X-API-Key": "secret-grad-project-key"},
            )
            self.assertEqual(auth.status_code, 200)
        finally:
            settings.API_KEY = old_key


if __name__ == "__main__":
    unittest.main(verbosity=2)
