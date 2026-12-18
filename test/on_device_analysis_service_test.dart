import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_crack_detection/services/on_device_analysis_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.smartcrack/on_device_analysis');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('sends image path to local inference and maps crack results', () async {
    const imagePath = 'C:\\cache\\wall.jpg';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'analyzeImage');
      expect(call.arguments, {'imagePath': imagePath});
      return {
        'success': true,
        'crack_detected': true,
        'crack_count': 1,
        'message_ar': 'تم اكتشاف شرخ محتمل.',
        'safety_notice_ar': 'يلزم فحص مهندس مختص.',
        'image_width': 640,
        'image_height': 480,
        'detections': [
          {
            'class_name': 'crack',
            'confidence': 0.91,
            'bounding_box': {'x': 10, 'y': 20, 'width': 80, 'height': 160},
            'mask_area_pixels': 120,
            'orientation_hint': 'رأسي تقريبًا',
          },
        ],
      };
    });

    final result =
        await OnDeviceAnalysisService().analyzeImage(File(imagePath));

    expect(result.crackDetected, isTrue);
    expect(result.crackCount, 1);
    expect(result.localImagePath, imagePath);
    expect(result.detections.single.confidence, 0.91);
    expect(result.analysis, isNotNull);
    expect(result.annotatedImageUrl, isNull);
  });

  test('rejects malformed local inference responses', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => {'success': true});

    await expectLater(
      OnDeviceAnalysisService().analyzeImage(File('wall.jpg')),
      throwsA(isA<OnDeviceAnalysisException>()),
    );
  });
}
