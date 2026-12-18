import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/analysis_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool? _modelReady;
  String? _modelError;
  bool _checking = false;

  Future<void> _checkModel() async {
    setState(() => _checking = true);
    try {
      final ready =
          await context.read<AnalysisProvider>().checkModelReadiness();
      if (!mounted) return;
      setState(() {
        _checking = false;
        _modelReady = ready;
        _modelError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _modelReady = false;
        _modelError = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'التحليل على هذا الهاتف',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'النموذج مضمّن داخل التطبيق. تحليل الصور وسجل الفحوصات يعملان محليًا دون خادم أو اتصال باللابتوب.',
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _checking ? null : _checkModel,
                      icon: _checking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.memory_rounded),
                      label: const Text('فحص جاهزية النموذج على الهاتف'),
                    ),
                    if (_modelReady != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _modelReady!
                            ? 'النموذج جاهز للتحليل محليًا.'
                            : _modelError ??
                                'تعذر تحميل النموذج على هذا الهاتف.',
                        style: TextStyle(
                          color: _modelReady!
                              ? AppTheme.successGreen
                              : AppTheme.alertCoral,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const _SettingsInfoCard(
              icon: Icons.info_outline_rounded,
              iconColor: AppTheme.primaryNavy,
              title: 'عن التطبيق',
              subtitle:
                  '${AppConstants.appSubtitle}\nيستخدم Flutter وONNX Runtime لتشغيل نموذج YOLO26n-seg على الهاتف.',
            ),
            const SizedBox(height: 8),
            const _SettingsInfoCard(
              icon: Icons.privacy_tip_outlined,
              iconColor: AppTheme.secondaryTeal,
              title: 'سياسة الخصوصية',
              subtitle:
                  'تتم معالجة الصور وحفظ سجل الفحوصات على الهاتف فقط؛ لا تُرسل الصور إلى خادم.',
            ),
            const SizedBox(height: 8),
            const _SettingsInfoCard(
              icon: Icons.contact_support_outlined,
              iconColor: AppTheme.primaryNavy,
              title: 'معلومات التواصل',
              subtitle:
                  'فريق مشروع التخرج — قسم هندسة البرمجيات والذكاء الاصطناعي\nsupport@smart-crack-system.local',
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsInfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _SettingsInfoCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: iconColor,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    softWrap: true,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, softWrap: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
