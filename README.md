# Mobile App — Flutter (Arabic RTL + Material 3)

تطبيق عربي بالكامل يدعم اتجاه **RTL** ومصمم وفق **Material Design 3**. نموذج `crack_seg.onnx` مضمّن داخل تطبيق Android ويعمل عبر ONNX Runtime على الهاتف؛ تحليل الصور وسجل الفحوصات محليان ولا يحتاجان إلى خادم أو إنترنت.

## التشغيل المحلي على Android
```bash
flutter pub get
flutter run
```

## بناء APK
```bash
flutter build apk --release
```
ينتج الملف في `build/app/outputs/flutter-apk/app-release.apk`. يتضمن APK نموذج ONNX ومحرك التشغيل، لذلك يكون حجمه أكبر من تطبيق Flutter اعتيادي.

## الاختبارات
```bash
flutter test
```
