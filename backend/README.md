# Backend — FastAPI & ONNX Crack Segmentation

خادم REST API مبني بـ **FastAPI** لتشغيل نموذج `crack_seg.onnx` عبر **ONNX Runtime** ومعالجة الصور بـ **OpenCV** وحفظ النتائج في **SQLite**.

## التشغيل المحلي
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

بعد التشغيل، افتح التوثيق التفاعلي عبر: `http://localhost:8000/docs`.

## الاختبارات
```bash
PYTHONPATH=. python3 -m unittest tests/test_backend.py -v
```
