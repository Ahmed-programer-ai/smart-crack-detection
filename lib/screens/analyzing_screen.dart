import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../providers/analysis_provider.dart';
import 'results_screen.dart';

class AnalyzingScreen extends StatefulWidget {
  const AnalyzingScreen({super.key});

  @override
  State<AnalyzingScreen> createState() => _AnalyzingScreenState();
}

class _AnalyzingScreenState extends State<AnalyzingScreen> {
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _runAnalysis());
    }
  }

  Future<void> _runAnalysis() async {
    final provider = context.read<AnalysisProvider>();
    final ok = await provider.analyzeSelectedImage();
    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ResultsScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AnalysisProvider>();

    return PopScope(
      canPop: !provider.isAnalyzing,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تحليل الصورة'),
          automaticallyImplyLeading: !provider.isAnalyzing,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: provider.isAnalyzing
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      SizedBox(
                        width: 68,
                        height: 68,
                        child: CircularProgressIndicator(strokeWidth: 5),
                      ),
                      SizedBox(height: 24),
                      Text(
                        'جاري تحليل الصورة واكتشاف الشروخ...',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryNavy,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'يتم فحص الصورة عبر نموذج الذكاء الاصطناعي وتحديد أماكن الشروخ المحتملة.',
                        style: TextStyle(color: Colors.black54, height: 1.5),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.wifi_off_rounded,
                        size: 64,
                        color: AppTheme.alertCoral,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        provider.errorMessage ?? 'تعذر إتمام التحليل.',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _runAnalysis,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('إعادة المحاولة'),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('العودة للرئيسية'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
