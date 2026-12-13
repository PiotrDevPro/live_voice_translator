import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';
import 'package:whisper_ggml/whisper_ggml.dart';
import '../core/constants.dart';
import '../models/transcription_result.dart';
import 'model_download_service.dart';

/// Service wrapping whisper_ggml for speech-to-text.
///
/// Uses WhisperModel.tiny (ggml-tiny.bin) for fast CPU inference (~1.5–2 s
/// per phrase on Android 10), with `isNoTimestamps: true` and
/// `splitOnWord: false` to maximize throughput in real-time use.
///
/// Language detection is performed by ML Kit's [LanguageIdentifier] on the
/// output text rather than relying on Whisper's audio-level auto-detection,
/// which is unreliable on short audio chunks.
class WhisperService {
  static WhisperService? _instance;
  late final WhisperController _controller;
  LanguageIdentifier? _langIdentifier;
  bool _initialized = false;

  WhisperService._() {
    _controller = WhisperController();
  }

  static WhisperService getInstance() {
    _instance ??= WhisperService._();
    return _instance!;
  }

  WhisperController get controller => _controller;

  /// Initialize: download model if needed, load into controller
  Future<void> initialize() async {
    if (_initialized) return;

    final downloadService = ModelDownloadService.getInstance();
    final modelPath = await downloadService.modelFilePath;

    if (!File(modelPath).existsSync()) {
      throw Exception('Whisper model not found at $modelPath. '
          'Please run initialization first.');
    }

    // Create ML Kit LanguageIdentifier for post-transcription text analysis.
    // Confidence threshold 0.5 gives a good balance — only returns a result
    // when the model is reasonably sure.
    _langIdentifier = LanguageIdentifier(confidenceThreshold: 0.5);

    _initialized = true;
  }

  /// Normalise a full BCP-47 locale (e.g. 'ru-RU', 'zh-CN') to our
  /// short 2-letter codes. Falls back to 'en' for unsupported languages.
  String _normalizeLangCode(String locale) {
    if (locale.length < 2) return 'en';
    final prefix = locale.substring(0, 2).toLowerCase();
    if (AppConstants.supportedLanguages.contains(prefix)) return prefix;
    return 'en';
  }

  /// Identify the language of [text] using ML Kit, returning a BCP-47 code.
  Future<String> _identifyLanguageAsync(String text) async {
    if (text.isEmpty || _langIdentifier == null) return 'en';
    try {
      final code = await _langIdentifier!
          .identifyLanguage(text)
          .timeout(const Duration(milliseconds: 100));
      return _normalizeLangCode(code);
    } catch (_) {
      return 'en';
    }
  }

  /// Transcribe audio file with auto language detection.
  /// Returns recognized text and detected language.
  ///
  /// Language detection is done **on the output text** via ML Kit
  /// (not via Whisper's internal `lang: 'auto'`), because Whisper
  /// frequently misidentifies the language of short audio chunks.
  ///
  /// Speed optimisations: `withSegments: false` (skips timestamp post-processing)
  /// and `splitOnWord: false` to minimise C++ backend work.
  ///
  /// When [audioSampleRate] is provided, it's used in diagnostic messages.
  ///
  /// [initialPrompt] helps Whisper's tiny model handle non-English scripts
  /// correctly: providing a short phrase in the expected language biases the
  /// decoder toward the right character set (e.g. Cyrillic for Russian).
  ///
  /// The call is wrapped in [runZoned] to intercept [debugPrint] calls from the
  /// `whisper_ggml` package (which uses [debugPrint] internally), capturing them
  /// for diagnostics when the transcription returns `null`.
  Future<TranscriptionResult?> transcribe(String audioPath, {int audioSampleRate = 16000, String? initialPrompt}) async {
    if (!_initialized) await initialize();

    // Capture debug prints from the whisper_ggml package internals
    final capturedLogs = <String>[];

    try {
      final result = await runZoned(
        () => _controller.transcribe(
          model: WhisperModel.tiny,
          audioPath: audioPath,
          lang: AppConstants.whisperModelLang, // 'auto'
          initialPrompt: initialPrompt,
          splitOnWord: false,    // no word-level splitting → faster inference
          withSegments: false,
          keepModelLoaded: true, // keep model warm between chunks
        ),
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) {
            capturedLogs.add(line);
            // Also let it through to the normal console so it's visible in
            // regular debug output too.
            parent.print(zone, line);
          },
        ),
      );

      // transcribe() returns null on error
      if (result == null) {
        // Report file size and sample rate for diagnostics
        final file = File(audioPath);
        final fileSizeKB = (await file.length()) ~/ 1024;
        final logsSuffix = capturedLogs.isEmpty
            ? ''
            : ' | whisper_ggml logs: ${capturedLogs.join(' ||| ')}';
        debugPrint('WhisperService.transcribe returned null for $audioPath '
            '($fileSizeKB KB, ${audioSampleRate}Hz)$logsSuffix');
        return null;
      }

      final text = _filterArtifacts(result.transcription.text.trim());

      // ── Use ML Kit to detect the actual language from the text ──
      final detectedLang = await _identifyLanguageAsync(text);

      // Duration not available from response, estimate from file size
      final file = File(audioPath);
      final fileSize = await file.length();
      final estimatedDuration = fileSize / (AppConstants.sampleRate * 2);

      return TranscriptionResult(
        text: text,
        detectedLanguage: detectedLang,
        durationSeconds: estimatedDuration,
      );
    } catch (e) {
      final logsSuffix = capturedLogs.isEmpty
          ? ''
          : ' | whisper_ggml logs: ${capturedLogs.join(' ||| ')}';
      debugPrint('WhisperService.transcribe error: $e$logsSuffix');
      return null;
    }
  }

  /// Strip known Whisper hallucinations / artifacts on silence or near-silence:
  ///   - empty brackets / parentheses: [...], (...)
  ///   - lone punctuation without surrounding letters
  ///   - single non-letter characters ('.', ',', '!', '?', '...', etc.)
  /// Returns the filtered text, or an empty string if only artifacts remain.
  String _filterArtifacts(String text) {
    if (text.isEmpty) return text;

    // Remove bracketed content like [...], (...), [музыка], etc.
    text = text.replaceAll(RegExp(r'\[.*?\]'), '').trim();
    text = text.replaceAll(RegExp(r'\(.*?\)'), '').trim();

    // If we have only punctuation or whitespace left, treat as empty
    if (text.isEmpty) return '';
    if (!RegExp(r'[a-zA-Zа-яА-ЯёЁäöüßÄÖÜẞ\d]').hasMatch(text)) return '';

    return text;
  }

  /// Release model resources
  Future<void> release() async {
    if (_initialized) {
      await _controller.releaseModel();
      _langIdentifier?.close();
      _langIdentifier = null;
      _initialized = false;
    }
  }
}