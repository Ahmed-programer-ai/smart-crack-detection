import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/local_history_service.dart';
import '../models/analysis_result.dart';
import '../services/on_device_analysis_service.dart';

class AnalysisProvider extends ChangeNotifier {
  final OnDeviceAnalysisService _analysisService;
  final LocalHistoryService _historyService;

  File? _selectedImage;
  bool _isAnalyzing = false;
  String? _errorMessage;
  AnalysisResultModel? _currentResult;
  List<AnalysisResultModel> _history = [];
  bool _saveToHistory = true;

  AnalysisProvider({
    OnDeviceAnalysisService? analysisService,
    LocalHistoryService? historyService,
  })  : _analysisService = analysisService ?? OnDeviceAnalysisService(),
        _historyService = historyService ?? LocalHistoryService();

  File? get selectedImage => _selectedImage;
  bool get isAnalyzing => _isAnalyzing;
  String? get errorMessage => _errorMessage;
  AnalysisResultModel? get currentResult => _currentResult;
  List<AnalysisResultModel> get history => List.unmodifiable(_history);
  bool get saveToHistory => _saveToHistory;
  Future<void> initialize() async {
    _history = await _historyService.loadHistory();
    notifyListeners();
  }

  void selectImage(File image) {
    _selectedImage = image;
    _errorMessage = null;
    notifyListeners();
  }

  void clearSelectedImage() {
    _selectedImage = null;
    _errorMessage = null;
    notifyListeners();
  }

  void setSaveToHistory(bool value) {
    _saveToHistory = value;
    notifyListeners();
  }

  Future<bool> checkModelReadiness() {
    return _analysisService.checkModelReady();
  }

  Future<bool> analyzeSelectedImage() async {
    // منع إرسال نفس الطلب عدة مرات أثناء التحليل
    if (_isAnalyzing || _selectedImage == null) {
      return false;
    }

    _isAnalyzing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _analysisService.analyzeImage(_selectedImage!);
      _currentResult = result;
      if (_saveToHistory) {
        await _historyService.saveInspection(result);
        _history = await _historyService.loadHistory();
      }
      _isAnalyzing = false;
      notifyListeners();
      return true;
    } on OnDeviceAnalysisException catch (e) {
      _errorMessage = e.messageAr;
      _isAnalyzing = false;
      notifyListeners();
      return false;
    } catch (error) {
      _errorMessage = 'فشل التحليل المحلي: $error';
      _isAnalyzing = false;
      notifyListeners();
      return false;
    }
  }

  void openHistoryResult(AnalysisResultModel record) {
    _currentResult = record;
    notifyListeners();
  }

  Future<void> deleteHistoryItem(AnalysisResultModel record) async {
    await _historyService.deleteInspection(record);
    _history = await _historyService.loadHistory();
    notifyListeners();
  }

  Future<void> clearAllHistory() async {
    await _historyService.clearAll();
    _history = [];
    notifyListeners();
  }
}
