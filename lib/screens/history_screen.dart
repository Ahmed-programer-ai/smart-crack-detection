import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../providers/analysis_provider.dart';
import 'results_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('yyyy/MM/dd - hh:mm a').format(dt);
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AnalysisProvider>();
    final items = provider.history;

    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل الفحوصات'),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              tooltip: 'مسح السجل بالكامل',
              icon: const Icon(Icons.delete_sweep_rounded),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('مسح سجل الفحوصات'),
                    content: const Text(
                      'هل تريد حذف جميع الفحوصات والصور المحفوظة نهائيًا؟',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('إلغاء'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('حذف الكل'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await provider.clearAllHistory();
                }
              },
            ),
        ],
      ),
      body: items.isEmpty
          ? const Center(
              child: Text(
                'لا توجد فحوصات محفوظة حتى الآن.',
                style: TextStyle(fontSize: 16, color: Colors.black54),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final record = items[index];
                final detected = record.crackDetected;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: (detected
                              ? AppTheme.alertCoral
                              : AppTheme.successGreen)
                          .withOpacity(0.15),
                      foregroundColor:
                          detected ? AppTheme.alertCoral : AppTheme.successGreen,
                      child: Icon(
                        detected
                            ? Icons.warning_amber_rounded
                            : Icons.check_circle_rounded,
                      ),
                    ),
                    title: Text(
                      detected
                          ? 'تم رصد ${record.crackCount} شرخ/شروخ'
                          : 'لم يتم اكتشاف شروخ',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(_formatDate(record.createdAt)),
                    trailing: IconButton(
                      tooltip: 'حذف الفحص',
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppTheme.alertCoral),
                      onPressed: () => provider.deleteHistoryItem(record),
                    ),
                    onTap: () {
                      provider.openHistoryResult(record);
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ResultsScreen()),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
