import 'package:google_mlkit_translation/google_mlkit_translation.dart';

/// Service wrapping Google ML Kit On-Device Translation
class TranslationService {
  static TranslationService? _instance;
  OnDeviceTranslator? _translator;
  String _currentSource = '';
  String _currentTarget = '';

  TranslationService._();

  static TranslationService getInstance() {
    _instance ??= TranslationService._();
    return _instance!;
  }

  /// Map our BCP-47 codes to ML Kit TranslateLanguage
  TranslateLanguage? _toMlLanguage(String code) {
    switch (code) {
      case 'en': return TranslateLanguage.english;
      case 'ru': return TranslateLanguage.russian;
      case 'de': return TranslateLanguage.german;
      case 'es': return TranslateLanguage.spanish;
      case 'fr': return TranslateLanguage.french;
      case 'zh': return TranslateLanguage.chinese;
      default: return null;
    }
  }

  /// Translate text from sourceLanguage to targetLanguage.
  /// Downloads language models on first use (handled by ML Kit).
  Future<String> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    if (text.isEmpty) return '';
    if (sourceLanguage == targetLanguage) return text;

    final sourceLang = _toMlLanguage(sourceLanguage);
    final targetLang = _toMlLanguage(targetLanguage);

    if (sourceLang == null || targetLang == null) {
      return text; // can't translate, return original
    }

    // Reuse translator if source/target unchanged
    if (_translator == null ||
        _currentSource != sourceLanguage ||
        _currentTarget != targetLanguage) {
      _translator?.close();
      _translator = OnDeviceTranslator(
        sourceLanguage: sourceLang,
        targetLanguage: targetLang,
      );
      _currentSource = sourceLanguage;
      _currentTarget = targetLanguage;
    }

    try {
      final translated = await _translator!.translateText(text);
      return translated;
    } catch (e) {
      return text; // fallback
    }
  }

  /// Pre-download language model for offline use
  Future<bool> downloadLanguageModel(String code) async {
    final lang = _toMlLanguage(code);
    if (lang == null) return false;

    final manager = OnDeviceTranslatorModelManager();
    final isDownloaded = await manager.isModelDownloaded(lang.bcpCode);
    if (!isDownloaded) {
      return await manager.downloadModel(lang.bcpCode, isWifiRequired: false);
    }
    return true;
  }

  /// Check if language model is downloaded
  Future<bool> isLanguageModelDownloaded(String code) async {
    final lang = _toMlLanguage(code);
    if (lang == null) return false;

    final manager = OnDeviceTranslatorModelManager();
    return await manager.isModelDownloaded(lang.bcpCode);
  }

  /// Release resources
  void dispose() {
    _translator?.close();
    _translator = null;
  }
}