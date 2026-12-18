# المرحلة العاشرة: دليل التشغيل المحلي والنشر (Deployment Guide)

## 1. تشغيل تطبيق Android دون خادم
يتضمن التطبيق نموذج `crack_seg.onnx` ومحرك ONNX Runtime. لا حاجة إلى تثبيت Python أو تشغيل FastAPI على الحاسوب أو الهاتف.

لتشغيل التطبيق أثناء التطوير:
```bash
cd mobile
flutter pub get
flutter run
```

لبناء APK للتثبيت على الهاتف:
```bash
cd mobile
flutter build apk --release
```
ينتج الملف في `mobile/build/app/outputs/flutter-apk/app-release.apk`. يتضمن الملف النموذج ومكتبة ONNX Runtime لأجهزة Android.

## 2. تشغيل FastAPI الاختياري
الخادم التالي مطلوب فقط عند اختبار REST API؛ تطبيق Android لا يتصل به.
```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate   # على ويندوز: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

## 3. أذونات Android
تمت إضافة الأذونات التالية في `mobile/android/app/src/main/AndroidManifest.xml`:
- `android.permission.CAMERA`
- `android.permission.READ_MEDIA_IMAGES` (لأندرويد 13+)
- `android.permission.READ_EXTERNAL_STORAGE` (لأندرويد 12 وأقل)

## 4. نشر خادم API الاختياري وإدارة المفاتيح
يمكن نشر مجلد `backend/` باستخدام Docker على أي خادم سحابي (Render / Railway / VPS):
```bash
cd backend
docker build -t smart-crack-api .
docker run -d -p 8000:8000 --env-file .env smart-crack-api
```

### حماية مفاتيح API ومتغيرات البيئة
- **لا تضع أي مفتاح API سري (مثل `SEARCH_API_KEY` أو `API_KEY`) داخل كود Flutter أبدًا**؛ لأن حزم APK يمكن تفكيكها بسهولة.
- احفظ جميع المفاتيح داخل ملف `.env` على الخادم فقط (مع استثنائه في `.gitignore`).
- فعّل HTTPS عبر Nginx أو Reverse Proxy في بيئة الإنتاج واضبط `PUBLIC_BASE_URL` على النطاق الرسمي.
