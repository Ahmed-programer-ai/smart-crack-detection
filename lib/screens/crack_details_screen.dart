import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_theme.dart';
import '../models/analysis_result.dart';

class CrackDetailsScreen extends StatelessWidget {
  final EngineeringGuidanceModel guidance;

  const CrackDetailsScreen({super.key, required this.guidance});

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !(await launchUrl(uri, mode: LaunchMode.externalApplication))) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح رابط المرجع.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الشرخ والمراجع')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: AppTheme.warningAmber.withOpacity(0.12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_rounded, color: AppTheme.warningAmber),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          guidance.classificationNotice,
                          style: const TextStyle(height: 1.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _InfoSection(
                title: 'الملخص والتحليل المرصود',
                icon: Icons.description_rounded,
                body: '${guidance.summaryAr}\n\n${guidance.observedPatternAr}',
              ),
              _BulletSection(
                title: 'الأسباب المحتملة',
                icon: Icons.help_outline_rounded,
                items: guidance.possibleCausesAr,
              ),
              _BulletSection(
                title: 'العوامل التي قد تزيد المشكلة',
                icon: Icons.trending_up_rounded,
                items: guidance.aggravatingFactorsAr,
              ),
              _BulletSection(
                title: 'طرق المعالجة والمتابعة المقترحة',
                icon: Icons.build_circle_outlined,
                items: guidance.remediationOptionsAr,
              ),
              _BulletSection(
                title: 'متى يجب الاستعانة بمهندس إنشائي فورًا؟',
                icon: Icons.engineering_rounded,
                items: guidance.whenToCallEngineerAr,
                accentColor: AppTheme.alertCoral,
              ),
              const SizedBox(height: 8),
              const Text(
                'المصادر والمراجع الهندسية الموثوقة',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...guidance.sources.map(
                (src) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => _openUrl(context, src.url),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.link_rounded,
                            color: AppTheme.primaryNavy,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  src.title,
                                  softWrap: true,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${src.organization} — تاريخ الوصول: ${src.accessedDate}',
                                  softWrap: true,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.open_in_new_rounded),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                color: Colors.grey.shade100,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    guidance.safetyDisclaimerAr,
                    style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final String body;

  const _InfoSection({
    required this.title,
    required this.icon,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primaryNavy),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(body, style: const TextStyle(height: 1.55)),
          ],
        ),
      ),
    );
  }
}

class _BulletSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> items;
  final Color accentColor;

  const _BulletSection({
    required this.title,
    required this.icon,
    required this.items,
    this.accentColor = AppTheme.primaryNavy,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accentColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('• ', style: TextStyle(color: accentColor, fontWeight: FontWeight.bold)),
                    Expanded(child: Text(item, style: const TextStyle(height: 1.5))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
