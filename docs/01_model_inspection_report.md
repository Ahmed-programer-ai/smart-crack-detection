# المرحلة الأولى: تقرير فحص النموذج (`crack_seg.onnx`)

- **اسم الملف**: `crack_seg.onnx` (`10.56 MB`)
- **المعمارية (Architecture)**: Ultralytics **YOLO26n-seg** (`head: Segment26`)
- **Framework**: مُصدَّر من **PyTorch / Ultralytics (v8.4.172)** ويعمل عبر **ONNX Runtime**
- **نوع المهمة**: Instance Segmentation (`task: segment`)
- **Input Shape**: `images` بأبعاد `[1, 3, 640, 640]` (`float32`، ألوان RGB مطبّعة `[0, 1]` مع Letterbox Resize)
- **Output Shape**:
  - `output0`: `[1, 37, 8400]` (4 إحداثيات للصندوق + 1 درجة ثقة + 32 معامل قناع)
  - `output1`: `[1, 32, 160, 160]` (32 قناعًا أوليًا)
- **Classes**: `{0: 'crack'}` (فئة واحدة فقط)
- **NMS**: غير مدمج (`end2end: False`)، ويُنفَّذ في Python Backend مع تصفية الأقنعة الفارغة.
- **التصنيف**: **مناسب للاستخدام مباشرة** في اكتشاف الشروخ وتحديد مكانها وحساب درجة الثقة، مع الالتزام بعدم ادعاء تصنيف نوع الشرخ الإنشائي من النموذج وحده.
