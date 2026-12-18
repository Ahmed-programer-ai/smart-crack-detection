import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/analysis_result.dart';

class LocalHistoryService {
  Future<List<AnalysisResultModel>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(AppConstants.historyStorageKey) ?? [];
    final results = <AnalysisResultModel>[];
    for (final raw in rawList) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        results.add(AnalysisResultModel.fromJson(map));
      } catch (_) {
        // تجاهل السجلات التالفة
      }
    }
    return results;
  }

  Future<void> saveInspection(AnalysisResultModel item) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await loadHistory();
    current.removeWhere(
      (e) =>
          (item.inspectionId != null && e.inspectionId == item.inspectionId) ||
          (e.createdAt == item.createdAt),
    );
    current.insert(0, item);
    final encoded = current.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(AppConstants.historyStorageKey, encoded);
  }

  Future<void> deleteInspection(AnalysisResultModel item) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await loadHistory();
    current.removeWhere(
      (e) =>
          (item.inspectionId != null && e.inspectionId == item.inspectionId) ||
          (e.createdAt == item.createdAt),
    );
    final encoded = current.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(AppConstants.historyStorageKey, encoded);

    // حذف الصورة المحلية إذا كانت ضمن مجلد مؤقت للتطبيق
    if (item.localImagePath != null) {
      try {
        final f = File(item.localImagePath!);
        if (await f.exists() && f.path.contains('cache')) {
          await f.delete();
        }
      } catch (_) {}
    }
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.historyStorageKey);
  }

}
