import 'package:flutter_test/flutter_test.dart';
import 'package:smart_crack_detection/models/analysis_result.dart';

void main() {
  group('AnalysisResultModel JSON Parsing', () {
    test('parses no-crack response with safety disclaimer', () {
      final json = {
        'success': true,
        'inspection_id': 'abc-123',
        'created_at': '2026-12-05T12:00:00Z',
        'crack_detected': false,
        'crack_count': 0,
        'message_ar': 'لم يتم اكتشاف أي شروخ في الصورة.',
        'safety_notice_ar': 'عدم اكتشاف شرخ لا يعني ضمان السلامة الإنشائية.',
        'image_width': 640,
        'image_height': 640,
        'detections': [],
        'annotated_image': null,
        'analysis': null,
      };

      final model = AnalysisResultModel.fromJson(json);
      expect(model.crackDetected, isFalse);
      expect(model.crackCount, 0);
      expect(model.detections, isEmpty);
      expect(model.safetyNoticeAr, contains('السلامة الإنشائية'));
    });

    test('parses crack-detected response with bounding box and sources', () {
      final json = {
        'success': true,
        'inspection_id': 'def-456',
        'created_at': '2026-12-05T12:05:00Z',
        'crack_detected': true,
        'crack_count': 1,
        'message_ar': 'تم اكتشاف 1 شرخ/شروخ محتملة في الصورة.',
        'safety_notice_ar': 'تنبيه هندسي.',
        'image_width': 800,
        'image_height': 600,
        'detections': [
          {
            'class_name': 'crack',
            'confidence': 0.89,
            'bounding_box': {'x': 100, 'y': 120, 'width': 180, 'height': 240},
            'mask_area_pixels': 3450,
            'orientation_hint': 'مائل',
          }
        ],
        'annotated_image': 'http://10.0.2.2:8000/media/annotated/def-456.jpg',
        'analysis': {
          'classification_notice': 'النموذج يكتشف وجود الشرخ فقط.',
          'summary_ar': 'ملخص استرشادي.',
          'observed_pattern_ar': 'مائل',
          'possible_causes_ar': ['انكماش الجفاف'],
          'aggravating_factors_ar': ['تجمع المياه'],
          'remediation_options_ar': ['المراقبة الدورية'],
          'when_to_call_engineer_ar': ['اتساع الشرخ > 3 مم'],
          'safety_disclaimer_ar': 'لا يغني عن المهندس الإنشائي.',
          'sources': [
            {
              'title': 'ACI 224R-01',
              'organization': 'ACI',
              'url': 'https://www.concrete.org/Portals/0/Files/PDF/224R_01Ch3.pdf',
              'accessed_date': '2026-12-05',
            }
          ],
        },
      };

      final model = AnalysisResultModel.fromJson(json);
      expect(model.crackDetected, isTrue);
      expect(model.crackCount, 1);
      expect(model.detections.first.className, 'crack');
      expect(model.detections.first.confidence, 0.89);
      expect(model.analysis?.sources.length, 1);
    });
  });
}
