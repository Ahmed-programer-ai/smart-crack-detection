import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../providers/analysis_provider.dart';
import 'analyzing_screen.dart';

class PreviewScreen extends StatelessWidget {
  const PreviewScreen({super.key});

  Future<void> _replaceFromGallery(BuildContext context) async {
    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
      maxWidth: 1920,
    );
    if (picked != null && context.mounted) {
      context.read<AnalysisProvider>().selectImage(
            await Future.value(context.read<AnalysisProvider>().selectedImage)
                .then((_) => throw UnimplementedError()),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AnalysisProvider>();
    final image = provider.selectedImage;

    if (image == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('معاينة الصورة')),
        body: const Center(child: Text('لم يتم اختيار صورة.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('معاينة الصورة')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    color: Colors.black12,
                    child: Image.file(image, fit: BoxFit.contain),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                value: provider.saveToHistory,
                onChanged: provider.setSaveToHistory,
                title: const Text('حفظ النتيجة في سجل الفحوصات'),
                subtitle: const Text('يمكنك حذف أي فحص محفوظ في أي وقت'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const AnalyzingScreen()),
                  );
                },
                icon: const Icon(Icons.search_rounded),
                label: const Text(
                  'بدء التحليل',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.secondaryTeal,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        provider.clearSelectedImage();
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('إلغاء'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.swap_horiz_rounded),
                      label: const Text('اختيار صورة أخرى'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
