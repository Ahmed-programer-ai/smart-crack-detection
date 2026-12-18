class BoundingBoxModel {
  final int x;
  final int y;
  final int width;
  final int height;

  const BoundingBoxModel({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  factory BoundingBoxModel.fromJson(Map<String, dynamic> json) {
    return BoundingBoxModel(
      x: (json['x'] as num).toInt(),
      y: (json['y'] as num).toInt(),
      width: (json['width'] as num).toInt(),
      height: (json['height'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        'width': width,
        'height': height,
      };
}

class DetectionItemModel {
  final String className;
  final double confidence;
  final BoundingBoxModel boundingBox;
  final int maskAreaPixels;
  final String orientationHint;

  const DetectionItemModel({
    required this.className,
    required this.confidence,
    required this.boundingBox,
    required this.maskAreaPixels,
    required this.orientationHint,
  });

  factory DetectionItemModel.fromJson(Map<String, dynamic> json) {
    return DetectionItemModel(
      className: json['class_name'] as String? ?? 'crack',
      confidence: (json['confidence'] as num).toDouble(),
      boundingBox: BoundingBoxModel.fromJson(
        json['bounding_box'] as Map<String, dynamic>,
      ),
      maskAreaPixels: (json['mask_area_pixels'] as num?)?.toInt() ?? 0,
      orientationHint: json['orientation_hint'] as String? ?? 'غير محدد',
    );
  }

  Map<String, dynamic> toJson() => {
        'class_name': className,
        'confidence': confidence,
        'bounding_box': boundingBox.toJson(),
        'mask_area_pixels': maskAreaPixels,
        'orientation_hint': orientationHint,
      };
}

class ReferenceSourceModel {
  final String title;
  final String organization;
  final String url;
  final String accessedDate;

  const ReferenceSourceModel({
    required this.title,
    required this.organization,
    required this.url,
    required this.accessedDate,
  });

  factory ReferenceSourceModel.fromJson(Map<String, dynamic> json) {
    return ReferenceSourceModel(
      title: json['title'] as String,
      organization: json['organization'] as String,
      url: json['url'] as String,
      accessedDate: json['accessed_date'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'organization': organization,
        'url': url,
        'accessed_date': accessedDate,
      };
}

class EngineeringGuidanceModel {
  final String classificationNotice;
  final String summaryAr;
  final String observedPatternAr;
  final List<String> possibleCausesAr;
  final List<String> aggravatingFactorsAr;
  final List<String> remediationOptionsAr;
  final List<String> whenToCallEngineerAr;
  final String safetyDisclaimerAr;
  final List<ReferenceSourceModel> sources;

  const EngineeringGuidanceModel({
    required this.classificationNotice,
    required this.summaryAr,
    required this.observedPatternAr,
    required this.possibleCausesAr,
    required this.aggravatingFactorsAr,
    required this.remediationOptionsAr,
    required this.whenToCallEngineerAr,
    required this.safetyDisclaimerAr,
    required this.sources,
  });

  factory EngineeringGuidanceModel.fromJson(Map<String, dynamic> json) {
    return EngineeringGuidanceModel(
      classificationNotice: json['classification_notice'] as String? ?? '',
      summaryAr: json['summary_ar'] as String? ?? '',
      observedPatternAr: json['observed_pattern_ar'] as String? ?? '',
      possibleCausesAr:
          List<String>.from(json['possible_causes_ar'] ?? const []),
      aggravatingFactorsAr:
          List<String>.from(json['aggravating_factors_ar'] ?? const []),
      remediationOptionsAr:
          List<String>.from(json['remediation_options_ar'] ?? const []),
      whenToCallEngineerAr:
          List<String>.from(json['when_to_call_engineer_ar'] ?? const []),
      safetyDisclaimerAr: json['safety_disclaimer_ar'] as String? ?? '',
      sources: (json['sources'] as List<dynamic>? ?? [])
          .map((e) => ReferenceSourceModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'classification_notice': classificationNotice,
        'summary_ar': summaryAr,
        'observed_pattern_ar': observedPatternAr,
        'possible_causes_ar': possibleCausesAr,
        'aggravating_factors_ar': aggravatingFactorsAr,
        'remediation_options_ar': remediationOptionsAr,
        'when_to_call_engineer_ar': whenToCallEngineerAr,
        'safety_disclaimer_ar': safetyDisclaimerAr,
        'sources': sources.map((s) => s.toJson()).toList(),
      };
}

class AnalysisResultModel {
  final bool success;
  final String? inspectionId;
  final String createdAt;
  final bool crackDetected;
  final int crackCount;
  final String messageAr;
  final String safetyNoticeAr;
  final int imageWidth;
  final int imageHeight;
  final List<DetectionItemModel> detections;
  final String? annotatedImageUrl;
  final String? originalImageUrl;
  final String? localImagePath;
  final EngineeringGuidanceModel? analysis;

  const AnalysisResultModel({
    required this.success,
    this.inspectionId,
    required this.createdAt,
    required this.crackDetected,
    required this.crackCount,
    required this.messageAr,
    required this.safetyNoticeAr,
    required this.imageWidth,
    required this.imageHeight,
    required this.detections,
    this.annotatedImageUrl,
    this.originalImageUrl,
    this.localImagePath,
    this.analysis,
  });

  factory AnalysisResultModel.fromJson(
    Map<String, dynamic> json, {
    String? localImagePath,
  }) {
    return AnalysisResultModel(
      success: json['success'] as bool? ?? true,
      inspectionId: json['inspection_id'] as String?,
      createdAt: json['created_at'] as String? ?? DateTime.now().toIso8601String(),
      crackDetected: json['crack_detected'] as bool? ?? false,
      crackCount: (json['crack_count'] as num?)?.toInt() ?? 0,
      messageAr: json['message_ar'] as String? ?? '',
      safetyNoticeAr: json['safety_notice_ar'] as String? ?? '',
      imageWidth: (json['image_width'] as num?)?.toInt() ?? 0,
      imageHeight: (json['image_height'] as num?)?.toInt() ?? 0,
      detections: (json['detections'] as List<dynamic>? ?? [])
          .map((e) => DetectionItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      annotatedImageUrl: json['annotated_image'] as String?,
      originalImageUrl: json['original_image'] as String?,
      localImagePath: localImagePath ?? json['local_image_path'] as String?,
      analysis: json['analysis'] != null
          ? EngineeringGuidanceModel.fromJson(
              json['analysis'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'success': success,
        'inspection_id': inspectionId,
        'created_at': createdAt,
        'crack_detected': crackDetected,
        'crack_count': crackCount,
        'message_ar': messageAr,
        'safety_notice_ar': safetyNoticeAr,
        'image_width': imageWidth,
        'image_height': imageHeight,
        'detections': detections.map((d) => d.toJson()).toList(),
        'annotated_image': annotatedImageUrl,
        'original_image': originalImageUrl,
        'local_image_path': localImagePath,
        'analysis': analysis?.toJson(),
      };
}
