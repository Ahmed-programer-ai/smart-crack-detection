# توثيق REST API

## 1. فحص جاهزية الخادم
`GET /api/v1/health`

يعيد حالة الخادم، وهل تم تحميل `crack_seg.onnx`، والفئات المدعومة (`["crack"]`)، وأبعاد الإدخال (`[1, 3, 640, 640]`).

## 2. تحليل صورة جديدة
`POST /api/v1/analyze`
- **نوع الطلب**: `multipart/form-data`
- **الحقول**:
  - `file`: ملف الصورة (`JPEG`, `PNG`, `WEBP` بحد أقصى `10 MB`).
  - `save_result`: `true` أو `false` (افتراضي `true`).
  - `save_original`: `true` أو `false` (افتراضي `false` لحماية الخصوصية).
  - `conf_threshold`: اختياري بين `0.05` و `0.95`.

### مثال الاستجابة عند اكتشاف شرخ
```json
{
  "success": true,
  "inspection_id": "5b1f09a0-...",
  "created_at": "2026-12-05T14:20:00+00:00",
  "crack_detected": true,
  "crack_count": 1,
  "message_ar": "تم اكتشاف 1 شرخ/شروخ محتملة في الصورة.",
  "safety_notice_ar": "إخلاء مسؤولية هندسية...",
  "image_width": 640,
  "image_height": 640,
  "detections": [
    {
      "class_name": "crack",
      "confidence": 0.8593,
      "bounding_box": {"x": 110, "y": 67, "width": 327, "height": 506},
      "mask_area_pixels": 9021,
      "orientation_hint": "مائل"
    }
  ],
  "annotated_image": "http://localhost:8000/media/annotated/5b1f09a0-....jpg",
  "original_image": null,
  "analysis": {
    "classification_notice": "...",
    "possible_causes_ar": ["..."],
    "remediation_options_ar": ["..."],
    "sources": [
      {
        "title": "ACI 224R-01: Control of Cracking in Concrete Structures",
        "organization": "American Concrete Institute (ACI)",
        "url": "https://www.concrete.org/Portals/0/Files/PDF/224R_01Ch3.pdf",
        "accessed_date": "2026-12-05"
      }
    ]
  }
}
```

## 3. استرجاع النتائج وحذفها
- `GET /api/v1/results`: عرض أحدث الفحوصات المحفوظة.
- `GET /api/v1/results/{id}`: استرجاع فحص محدد.
- `DELETE /api/v1/results/{id}`: حذف الفحص والصور المرتبطة به من القرص.
