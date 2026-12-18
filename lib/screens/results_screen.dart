import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/analysis_result.dart';
import '../providers/analysis_provider.dart';
import '../widgets/crack_overlay_painter.dart';
import 'crack_details_screen.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final result = context.watch<AnalysisProvider>().currentResult;

    if (result == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('نتائج التحليل')),
        body: const Center(child: Text('لا توجد نتائج لعرضها حاليًا.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('نتائج التحليل')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: result.crackDetected
              ? _CrackFoundView(result: result)
              : _NoCrackView(result: result),
        ),
      ),
    );
  }
}

class _NoCrackView extends StatelessWidget {
  final AnalysisResultModel result;

  const _NoCrackView({required this.result});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: AppTheme.successGreen.withOpacity(0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.successGreen,
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    result.messageAr.isNotEmpty
                        ? result.messageAr
                        : 'لم يتم اكتشاف أي شروخ في الصورة.',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.successGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (result.localImagePath != null &&
            File(result.localImagePath!).existsSync())
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              File(result.localImagePath!),
              height: 280,
              fit: BoxFit.contain,
            ),
          ),
        const SizedBox(height: 16),
        Card(
          color: AppTheme.warningAmber.withOpacity(0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: AppTheme.warningAmber),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    result.safetyNoticeAr,
                    style: const TextStyle(height: 1.5, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CrackFoundView extends StatelessWidget {
  final AnalysisResultModel result;

  const _CrackFoundView({required this.result});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: AppTheme.alertCoral.withOpacity(0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppTheme.alertCoral,
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.messageAr,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.alertCoral,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'عدد الشروخ المكتشفة: ${result.crackCount}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (result.localImagePath != null &&
            File(result.localImagePath!).existsSync())
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: result.imageWidth > 0 && result.imageHeight > 0
                  ? result.imageWidth / result.imageHeight
                  : 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(result.localImagePath!),
                    fit: BoxFit.contain,
                  ),
                  CustomPaint(
                    painter: CrackOverlayPainter(
                      detections: result.detections,
                      imageWidth: result.imageWidth,
                      imageHeight: result.imageHeight,
                    ),
                  ),
                ],
              ),
            ),
          )
        else if (result.annotatedImageUrl != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              result.annotatedImageUrl!,
              height: 300,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) {
                if (result.localImagePath != null &&
                    File(result.localImagePath!).existsSync()) {
                  return Image.file(
                    File(result.localImagePath!),
                    height: 300,
                    fit: BoxFit.contain,
                  );
                }
                return const SizedBox(
                  height: 180,
                  child: Center(child: Text('تعذر تحميل الصورة المحددة.')),
                );
              },
            ),
          ),
        const SizedBox(height: 16),
        const Text(
          'تفاصيل الاكتشافات',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...result.detections.asMap().entries.map((entry) {
          final index = entry.key + 1;
          final det = entry.value;
          final confPercent = (det.confidence * 100).toStringAsFixed(1);
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: AppTheme.alertCoral.withOpacity(0.15),
                    foregroundColor: AppTheme.alertCoral,
                    child: Text('#$index'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'شرخ مكتشف (${det.className}) — الثقة: $confPercent%',
                          softWrap: true,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'الاتجاه التقريبي: ${det.orientationHint}\n'
                          'الموقع: (${det.boundingBox.x}, ${det.boundingBox.y}) | '
                          'الأبعاد: ${det.boundingBox.width}×${det.boundingBox.height} بكسل',
                          softWrap: true,
                          style: const TextStyle(height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 12),
        if (result.analysis != null)
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      CrackDetailsScreen(guidance: result.analysis!),
                ),
              );
            },
            icon: const Icon(Icons.menu_book_rounded),
            label: const Text(
              'عرض تفاصيل الشرخ والأسباب وطرق المعالجة',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryNavy,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
      ],
    );
  }
}
