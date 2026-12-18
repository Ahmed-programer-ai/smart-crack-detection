import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../models/analysis_result.dart';

class OnDeviceAnalysisException implements Exception {
  final String messageAr;

  const OnDeviceAnalysisException(this.messageAr);

  @override
  String toString() => messageAr;
}

class OnDeviceAnalysisService {
  static const MethodChannel _channel =
      MethodChannel('com.smartcrack/on_device_analysis');

  Future<bool> checkModelReady() async {
    try {
      final ready = await _channel.invokeMethod<bool>('checkModel');
      if (ready == null) {
        throw const OnDeviceAnalysisException(
          'لم يستجب محرك التحليل المحلي بحالة النموذج.',
        );
      }
      return ready;
    } on PlatformException catch (error) {
      throw OnDeviceAnalysisException(
        error.message ?? 'تعذر تحميل نموذج التحليل على الهاتف.',
      );
    }
  }

  Future<AnalysisResultModel> analyzeImage(File imageFile) async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'analyzeImage',
        {'imagePath': imageFile.path},
      );
      if (raw == null) {
        throw const OnDeviceAnalysisException(
          'لم يُرجع محرك التحليل نتيجة.',
        );
      }

      final decoded = jsonDecode(jsonEncode(raw));
      if (decoded is! Map<String, dynamic>) {
        throw const OnDeviceAnalysisException(
          'محرك التحليل أعاد نتيجة بتنسيق غير صالح.',
        );
      }
      final response = decoded;
      final rawDetections = response['detections'];
      final detected = response['crack_detected'];
      final crackCount = response['crack_count'];
      final imageWidth = response['image_width'];
      final imageHeight = response['image_height'];
      final message = response['message_ar'];
      final safetyNotice = response['safety_notice_ar'];
      if (response['success'] != true ||
          detected is! bool ||
          rawDetections is! List<dynamic> ||
          crackCount is! num ||
          imageWidth is! num ||
          imageHeight is! num ||
          message is! String ||
          safetyNotice is! String ||
          message.isEmpty ||
          safetyNotice.isEmpty ||
          crackCount.toInt() != rawDetections.length ||
          detected != rawDetections.isNotEmpty ||
          imageWidth <= 0 ||
          imageHeight <= 0) {
        throw const OnDeviceAnalysisException(
          'محرك التحليل أعاد بيانات ناقصة أو غير متوافقة.',
        );
      }
      final detections = rawDetections.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const OnDeviceAnalysisException(
            'بيانات أحد الاكتشافات غير صالحة.',
          );
        }
        return item;
      }).toList(growable: false);
      final analysis = detected ? _buildGuidance(detections) : null;
      final now = DateTime.now().toUtc();

      return AnalysisResultModel(
        success: true,
        inspectionId: 'local-${now.microsecondsSinceEpoch}',
        createdAt: now.toIso8601String(),
        crackDetected: detected,
        crackCount: crackCount.toInt(),
        messageAr: message,
        safetyNoticeAr: safetyNotice,
        imageWidth: imageWidth.toInt(),
        imageHeight: imageHeight.toInt(),
        detections:
            detections.map(DetectionItemModel.fromJson).toList(growable: false),
        localImagePath: imageFile.path,
        analysis: analysis,
      );
    } on PlatformException catch (error) {
      throw OnDeviceAnalysisException(
        error.message ?? 'فشل تحليل الصورة على الهاتف.',
      );
    }
  }

  EngineeringGuidanceModel _buildGuidance(
    List<Map<String, dynamic>> detections,
  ) {
    final items = detections.map(DetectionItemModel.fromJson).toList();
    final orientations = items
        .map((item) => item.orientationHint)
        .where((orientation) => orientation.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final orientation =
        orientations.isEmpty ? 'غير محدد' : orientations.join('، ');
    const accessedDate = '2026-12-05';

    return EngineeringGuidanceModel(
      classificationNotice:
          'النموذج يكتشف الشروخ ويحدد موقعها ومساحتها واتجاهها الظاهر فقط؛ ولا يشخّص نوع الشرخ الإنشائي أو سببه.',
      summaryAr:
          'تم رصد ${items.length} شرخ/شروخ محتملة باتجاه هندسي ظاهر ($orientation). لا يمكن الجزم بخطورتها دون معاينة ميدانية من مهندس مختص.',
      observedPatternAr: 'الاتجاه الهندسي المرصود: $orientation',
      possibleCausesAr: const [
        'انكماش الجفاف وفقدان الرطوبة في الخرسانة أو اللياسة.',
        'الإجهادات الحرارية والتمدد والانكماش المقيد.',
        'هبوط التربة أو ضغط التربة المشبعة بالمياه على الحوائط.',
        'أحمال زائدة أو إجهادات قص أو تأثيرات زلزالية.',
      ],
      aggravatingFactorsAr: const [
        'تجمع المياه أو ضعف تصريف الأمطار قرب الأساسات.',
        'استمرار الرطوبة أو تآكل حديد التسليح ومونة البناء.',
        'التغير المستمر في الحرارة والرطوبة دون فواصل تمدد مناسبة.',
      ],
      remediationOptionsAr: const [
        'قِس عرض الشرخ وراقب تغيره دوريًا؛ فالصورة وحدها لا تحدد عمقه أو استمراره.',
        'عالج تجمع المياه والرطوبة حول الأساسات بعد تقييم مصدرها.',
        'لا تعالج الشرخ بمواد مالئة قبل التأكد من استقراره وعدم وجود سبب إنشائي.',
        'لا تزل أو تدعم أي عنصر إنشائي إلا بإشراف مهندس إنشائي مختص.',
      ],
      whenToCallEngineerAr: const [
        'إذا تجاوز عرض الشرخ 3 مم أو ازداد اتساعًا أو طولًا بمرور الوقت.',
        'إذا كان الشرخ مائلًا أو متقاطعًا في حائط حامل أو خرساني.',
        'إذا صاحبه صعوبة فتح الأبواب أو ميلان الأرضيات أو ترخيم الأسقف.',
        'عند وجود تسرب مياه مستمر أو تآكل ظاهر في الحديد أو المونة.',
      ],
      safetyDisclaimerAr:
          'هذا التقرير أداة استرشادية ولا يغني عن الفحص الميداني من مهندس إنشائي مرخص.',
      sources: [
        const ReferenceSourceModel(
          title: 'ACI 224R-01: Control of Cracking in Concrete Structures',
          organization: 'American Concrete Institute (ACI)',
          url: 'https://www.concrete.org/Portals/0/Files/PDF/224R_01Ch3.pdf',
          accessedDate: accessedDate,
        ),
        const ReferenceSourceModel(
          title: 'FEMA P-154: Rapid Visual Screening of Buildings',
          organization: 'Federal Emergency Management Agency (FEMA)',
          url:
              'https://www.fema.gov/sites/default/files/2020-07/fema_earthquakes_rapid-visual-screening-of-buildings-for-potential-seismic-hazards-a-handbook-third-edition-fema-p-154.pdf',
          accessedDate: accessedDate,
        ),
        const ReferenceSourceModel(
          title: 'Moisture in Basements: Foundation Wall Cracks',
          organization: 'University of Minnesota Extension',
          url:
              'https://extension.umn.edu/garden-and-home/home-maintenance/caring-for-a-home/moisture-in-basements-causes-and-solutions',
          accessedDate: accessedDate,
        ),
      ],
    );
  }
}
