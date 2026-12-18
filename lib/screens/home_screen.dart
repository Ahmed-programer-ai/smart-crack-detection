import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/analysis_provider.dart';
import 'history_screen.dart';
import 'preview_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 92,
        maxWidth: 1920,
      );
      if (picked == null || !mounted) return;

      context.read<AnalysisProvider>().selectImage(File(picked.path));
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const PreviewScreen()),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر الوصول إلى الكاميرا أو معرض الصور. تحقق من الأذونات.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appTitle),
        actions: [
          IconButton(
            tooltip: 'سجل الفحوصات',
            icon: const Icon(Icons.history_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'الإعدادات',
            icon: const Icon(Icons.settings_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: AppTheme.primaryNavy,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Row(
                        children: [
                          Icon(Icons.engineering_rounded, color: Colors.white, size: 28),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'الفحص الذكي لشروخ المباني',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Text(
                        'التقط صورة واضحة للحائط أو اخترها من المعرض؛ سيقوم نظام الذكاء الاصطناعي باكتشاف الشروخ وتحديد أماكنها وعرض إرشادات هندسية موثقة.',
                        style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_rounded, size: 24),
                label: const Text(
                  'التقاط صورة بالكاميرا',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.secondaryTeal,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_rounded, size: 24),
                label: const Text(
                  'اختيار صورة من المعرض',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'طريقة استخدام التطبيق',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _StepCard(
                number: '1',
                title: 'التقط صورة واضحة',
                subtitle: 'وجّه الكاميرا مباشرة نحو الحائط في إضاءة جيدة وتجنب الاهتزاز.',
                icon: Icons.center_focus_strong_rounded,
              ),
              const SizedBox(height: 10),
              _StepCard(
                number: '2',
                title: 'معاينة وبدء التحليل',
                subtitle: 'تأكد من وضوح المنطقة المصورة ثم اضغط على زر بدء التحليل.',
                icon: Icons.auto_awesome_rounded,
              ),
              const SizedBox(height: 10),
              _StepCard(
                number: '3',
                title: 'عرض النتائج والمصادر',
                subtitle: 'استعرض مواقع الشروخ المكتشفة ودرجة الثقة والإرشادات الهندسية الموثقة.',
                icon: Icons.fact_check_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;
  final IconData icon;

  const _StepCard({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.primaryNavy.withOpacity(0.1),
                  foregroundColor: AppTheme.primaryNavy,
                  child: Text(
                    number,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    softWrap: true,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(icon, color: AppTheme.secondaryTeal),
              ],
            ),
            const SizedBox(height: 8),
            Text(subtitle, softWrap: true, style: const TextStyle(height: 1.4)),
          ],
        ),
      ),
    );
  }
}
