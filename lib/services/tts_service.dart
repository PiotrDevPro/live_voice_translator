import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

/// Service for Text-To-Speech (TTS) using the system's offline voice.
///
/// Automatically selects the language matching the target translation language.
/// Persists the enabled/disabled state in SharedPreferences.
class TtsService {
  static TtsService? _instance;
  late final FlutterTts _tts;
  bool _isInitialized = false;
  bool _isEnabled = true; // default on
  bool _isSpeaking = false;

  /// Callback invoked when TTS starts/stops speaking.
  /// Used by AppState to pause/resume recording during playback.
  void Function(bool isSpeaking)? onSpeakingChanged;

  TtsService._();

  static TtsService getInstance() {
    _instance ??= TtsService._();
    return _instance!;
  }

  /// Whether TTS output is enabled (user preference).
  bool get isEnabled => _isEnabled;

  /// Whether TTS is currently speaking.
  bool get isSpeaking => _isSpeaking;

  /// Initialize: set up TTS engine and restore saved preference.
  Future<void> initialize() async {
    if (_isInitialized) return;

    _tts = FlutterTts();

    // Restore saved preference
    final prefs = await SharedPreferences.getInstance();
    _isEnabled = prefs.getBool(AppConstants.prefKeyTtsEnabled) ?? true;

    // Set up completion handlers
    _tts.setCompletionHandler(() {
      _isSpeaking = false;
      onSpeakingChanged?.call(false);
    });

    _tts.setErrorHandler((msg) {
      debugPrint('TTS error: $msg');
      _isSpeaking = false;
      onSpeakingChanged?.call(false);
    });

    _isInitialized = true;
  }

  /// Toggle TTS on/off and persist the preference.
  Future<void> toggle() async {
    if (!_isInitialized) await initialize();
    _isEnabled = !_isEnabled;

    // If turning off while speaking, stop immediately
    if (!_isEnabled && _isSpeaking) {
      await stop();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefKeyTtsEnabled, _isEnabled);
  }

  /// Speak the given [text] in the given [languageCode] (BCP-47, e.g. 'en').
  ///
  /// Returns `true` if speech started, `false` if TTS is disabled or already
  /// speaking (to avoid overlapping).
  Future<bool> speak(String text, String languageCode) async {
    if (!_isInitialized) await initialize();
    if (!_isEnabled || text.isEmpty) return false;
    if (_isSpeaking) {
      // Stop current utterance before starting a new one
      await stop();
    }

    try {
      // Map our BCP-47 codes to TTS locales
      final ttsLanguage = _mapToTtsLocale(languageCode);

      await _tts.setLanguage(ttsLanguage);
      // Moderate speech rate for clear output
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);

      _isSpeaking = true;
      onSpeakingChanged?.call(true);

      await _tts.speak(text);
      return true;
    } catch (e) {
      debugPrint('TTS speak error: $e');
      _isSpeaking = false;
      onSpeakingChanged?.call(false);
      return false;
    }
  }

  /// Stop current TTS utterance immediately.
  Future<void> stop() async {
    if (!_isInitialized) return;
    try {
      await _tts.stop();
    } catch (_) {}
    _isSpeaking = false;
    onSpeakingChanged?.call(false);
  }

  /// Release TTS resources.
  Future<void> dispose() async {
    await stop();
    _tts.setCompletionHandler(() {});
    _tts.setErrorHandler((_) {});
  }

  /// Map our 2-letter BCP-47 codes to the locale strings flutter_tts expects.
  String _mapToTtsLocale(String code) {
    switch (code) {
      case 'en':
        return 'en-US';
      case 'ru':
        return 'ru-RU';
      case 'de':
        return 'de-DE';
      case 'es':
        return 'es-ES';
      case 'fr':
        return 'fr-FR';
      case 'zh':
        return 'zh-CN';
      default:
        return 'en-US';
    }
  }
}
