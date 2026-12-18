import 'package:flutter/material.dart';

import '../models/analysis_result.dart';

class CrackOverlayPainter extends CustomPainter {
  final List<DetectionItemModel> detections;
  final int imageWidth;
  final int imageHeight;

  CrackOverlayPainter({
    required this.detections,
    required this.imageWidth,
    required this.imageHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (imageWidth <= 0 || imageHeight <= 0) return;

    final scaleX = size.width / imageWidth;
    final scaleY = size.height / imageHeight;

    final boxPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final fillPaint = Paint()
      ..color = const Color(0xFFFF5722).withOpacity(0.18)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < detections.length; i++) {
      final det = detections[i];
      final rect = Rect.fromLTWH(
        det.boundingBox.x * scaleX,
        det.boundingBox.y * scaleY,
        det.boundingBox.width * scaleX,
        det.boundingBox.height * scaleY,
      );
      canvas.drawRect(rect, fillPaint);
      canvas.drawRect(rect, boxPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CrackOverlayPainter oldDelegate) {
    return oldDelegate.detections != detections;
  }
}
