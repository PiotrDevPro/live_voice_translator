import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../core/languages.dart';
import '../models/transcription_result.dart';
import '../services/audio_service.dart';
import '../services/preferences_service.dart';
import '../services/subscription_service.dart';
import '../services/translation_service.dart';
import '../services/tts_service.dart';
import '../services/whisper_service.dart';

class AppState extends ChangeNotifier {
  late PreferencesService _prefs;
  late SubscriptionService _subscription;
  late AudioService _audio;
  late WhisperService _whisper;
  late TranslationService _translation;
  late TtsService _tts;

  bool _initialized = false;
  bool _isRecording = false;
  bool _isPaused = false;
  bool _isProcessing = false;
  bool _isTranslating = false;
  bool _isFirstLaunch = true;
  String _targetLanguage = 'en';
  String _sourceLanguage = ''; // will be set during init
  bool _isPro = false;
  int _remainingFreeSeconds = AppConstants.freeRecognitionSecondsPerDay;
  final List<TranscriptionResult> _results = [];
  String _currentTranscription = '';
  String _currentTranslation = '';
  String _currentDetectedLanguage = '';
  // ── Level meter ──
  double _currentAmplitude = 0; // 0..100 %
  Timer? _amplitudeTimer;

  // ── Chunk cycle ──
  Timer? _chunkTimer;
  int _chunkIndex = 0;
  bool _isWhisperBusy = false;  // true while Whisper transcribes
  bool _pendingChunk = false;   // true when a chunk is queued
  String _currentChunkPath = ''; // path of the currently recording chunk

  // ── Speech detection ──
  bool _hasActiveSpeech = false;
  DateTime? _speechStartTime;
  DateTime? _lastSpeechTime;
  static const double _speechThresholdPct = 5.0; // 5% amplitude = speech
  static const int _silenceTimeoutMs = 500; // ms of silence → early chunk end
  static const int _chunkDurationMs = 1600; // 1.6 seconds per chunk
  static const int _graceDelayMs = 100; // extra ms before stopping recording after silence

  // ── Accumulated transcription ──
  final List<String> _chunkTexts = []; // accumulated texts from each chunk
  Timer? _finalSilenceTimer; // 650 ms final silence → translate full phrase
  bool _isFinalizing = false; // true while translating the full phrase
  bool _hasUnfinalizedText = false; // true when new text arrived but not yet translated
  static const int _finalSilenceMs = 650; // ms of silence → finalize phrase

  // ── Interim (live) transcription ──
  bool _isInterim = false; // true while displaying live, not-yet-final text

  // ── Debug ──
  int _debugChunksSent = 0;
  String _debugLastError = '';
  double _debugAmplitudePct = 0.0;
  String _debugWhisperRaw = '';

  // ── Getters ──
  bool get isInitialized => _initialized;
  bool get isRecording => _isRecording;
  bool get isPaused => _isPaused;
  bool get isProcessing => _isProcessing;
  bool get isFirstLaunch => _isFirstLaunch;
  String get targetLanguage => _targetLanguage;
  String get sourceLanguage => _sourceLanguage;
  bool get isPro => _isPro;
  int get remainingFreeSeconds => _remainingFreeSeconds;
  List<TranscriptionResult> get results => List.unmodifiable(_results);
  String get currentTranscription => _currentTranscription;
  String get currentTranslation => _currentTranslation;
  String get currentDetectedLanguage => _currentDetectedLanguage;
  bool get isTranslating => _isTranslating;
  bool get isInterim => _isInterim;
  double get currentAmplitude => _currentAmplitude;
  bool get shouldShowPaywall => !_isPro && _remainingFreeSeconds <= 0;
  // ── Debug getters ──
  int get debugChunksSent => _debugChunksSent;
  String get debugLastError => _debugLastError;
  double get debugAmplitudePct => _debugAmplitudePct;
  String get debugWhisperRaw => _debugWhisperRaw;
  // ── TTS ──
  bool _isTtsSpeaking = false;
  bool get isTtsEnabled => _tts.isEnabled;
  bool get isTtsSpeaking => _isTtsSpeaking;
  String get resolvedTargetLanguage {
    // For UI display — when 'auto', show device language
    if (_targetLanguage == 'auto') return AppLanguages.deviceLanguageCode;
    return _targetLanguage;
  }

  /// Resolve actual target language for translation based on Smart Auto logic.
  /// When [targetLanguage] is 'auto':
  ///   - If detected speech language matches device language → translate to English
  ///   - Otherwise → translate to device language
  String _getTranslationTarget(String detectedLang) {
    if (_targetLanguage != 'auto') return _targetLanguage;
    final deviceLang = AppLanguages.deviceLanguageCode;
    // If speech is in device language → translate to English
    if (detectedLang == deviceLang) return 'en';
    // Otherwise → translate to device language
    return deviceLang;
  }

  // ── Initialization ──
  Future<void> initialize() async {
    _prefs = await PreferencesService.getInstance();
    _subscription = await SubscriptionService.getInstance();
    _audio = AudioService.getInstance();
    _whisper = WhisperService.getInstance();
    _translation = TranslationService.getInstance();
    _tts = TtsService.getInstance();
    await _tts.initialize();

    // When TTS starts/stops, update the flag so we don't record our own voice
    _tts.onSpeakingChanged = (isSpeaking) {
      _isTtsSpeaking = isSpeaking;
      if (isSpeaking) {
        // TTS just started: cancel any in-flight chunk timer so we don't
        // record the TTS output
        _chunkTimer?.cancel();
      } else {
        // TTS finished: resume if we were recording
        if (_isRecording && !_isPaused && !_isWhisperBusy) {
          _maybeStartPendingChunk();
        }
      }
      notifyListeners();
    };

    _isFirstLaunch = await _prefs.isFirstLaunch;
    final savedLang = await _prefs.getTargetLanguage();
    _targetLanguage = savedLang.isNotEmpty ? savedLang : AppLanguages.defaultTargetLanguage;
    final savedSource = await _prefs.getSourceLanguage();
    _sourceLanguage = savedSource.isNotEmpty ? savedSource : AppLanguages.deviceLanguageCode;
    _isPro = await _subscription.isPro;
    _remainingFreeSeconds = await _subscription.getRemainingFreeSeconds();
    _initialized = true;
    notifyListeners();
  }

  Future<void> completeFirstLaunch() async {
    _isFirstLaunch = false;
    await _prefs.setFirstLaunch(false);
    notifyListeners();
  }

  Future<void> setTargetLanguage(String code) async {
    _targetLanguage = code;
    await _prefs.setTargetLanguage(code);
    notifyListeners();
  }

  Future<void> setSourceLanguage(String code) async {
    _sourceLanguage = code;
    await _prefs.setSourceLanguage(code);
    notifyListeners();
  }

  /// Swap source and target languages.
  Future<void> swapLanguages() async {
    final tmp = _sourceLanguage;
    _sourceLanguage = _targetLanguage;
    _targetLanguage = tmp;
    await _prefs.setSourceLanguage(_sourceLanguage);
    await _prefs.setTargetLanguage(_targetLanguage);
    notifyListeners();
  }

  /// Toggle TTS on/off.
  Future<void> toggleTts() async {
    await _tts.toggle();
    notifyListeners();
  }

  // ── Recording (cyclic 1.6s WAV chunks) ──
  Future<void> startRecording() async {
    if (_isRecording || _isProcessing) return;
    if (!_isPro && _remainingFreeSeconds <= 0) { notifyListeners(); return; }
    final hasPerm = await _audio.hasPermission();
    if (!hasPerm) return;

    _results.clear();
    _currentTranscription = '';
    _currentTranslation = '';
    _currentDetectedLanguage = '';
    _debugChunksSent = 0;
    _debugLastError = '';
    _debugWhisperRaw = '';
    _chunkIndex = 0;
    _chunkTexts.clear();
    _isRecording = true;
    _isPaused = false;
    _isInterim = false;
    _isFinalizing = false;
    _hasUnfinalizedText = false;
    _hasActiveSpeech = false;
    _speechStartTime = null;
    _lastSpeechTime = null;
    _finalSilenceTimer?.cancel();
    _finalSilenceTimer = null;

    // Start amplitude polling (every 100 ms)
    _amplitudeTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _pollAmplitude(),
    );

    // Start the first 1.6 s chunk
    _startNextChunk();
    notifyListeners();
  }

  /// Poll microphone level via [AudioService.getAmplitudePercent]
  /// Also performs silence detection for early chunk end and phrase finalisation.
  Future<void> _pollAmplitude() async {
    final pct = await _audio.getAmplitudePercent();
    _debugAmplitudePct = pct;
    _currentAmplitude = pct;

    if (!_isRecording || _isPaused || _isTtsSpeaking) {
      notifyListeners();
      return;
    }

    final now = DateTime.now();
    final isChunkRecording = _currentChunkPath.isNotEmpty;

    if (pct > _speechThresholdPct) {
      // ── Speech detected ──
      if (!_hasActiveSpeech) {
        _hasActiveSpeech = true;
        _speechStartTime = now;
        _currentTranscription = '';
        notifyListeners();
      }
      _lastSpeechTime = now;

      // Cancel the final-silence timer because user is speaking again
      _finalSilenceTimer?.cancel();
      _finalSilenceTimer = null;

    } else if (_hasActiveSpeech && _lastSpeechTime != null) {
      // ── Silence after speech ──
      final silenceDuration = now.difference(_lastSpeechTime!).inMilliseconds;
      final speechDuration =
          _lastSpeechTime!.difference(_speechStartTime!).inMilliseconds;

      // If currently recording a chunk and silence >= 500 ms → early chunk end
      if (isChunkRecording && silenceDuration >= _silenceTimeoutMs && speechDuration >= (_chunkDurationMs ~/ 3)) {
        debugPrint('Silence ${silenceDuration}ms after ${speechDuration}ms speech — ending chunk early');
        _hasActiveSpeech = false;
        _chunkTimer?.cancel();
        _chunkTimer = null;
        // Small grace delay
        Future.delayed(const Duration(milliseconds: _graceDelayMs), () {
          if (_currentChunkPath.isNotEmpty) {
            _stopAndProcessChunk(_currentChunkPath);
          }
        });
      }

      // If NOT currently recording a chunk and silence >= final silence → finalise phrase
      if (!isChunkRecording &&
          !_isWhisperBusy &&
          !_isFinalizing &&
          _hasUnfinalizedText &&
          silenceDuration >= _finalSilenceMs) {
        debugPrint('Final silence ${silenceDuration}ms — finalising full phrase');
        _finalSilenceTimer?.cancel();
        _finalSilenceTimer = null;
        _finalizeFullPhrase();
      }
    }

    notifyListeners();
  }

  /// Start recording the next 1.6-second WAV chunk.
  /// If Whisper is busy or TTS is speaking, enqueue the request.
  void _startNextChunk() {
    if (!_isRecording || _isPaused) return;

    // Don't start a new chunk while TTS is playing (avoid recording our voice)
    if (_isTtsSpeaking) {
      _pendingChunk = true;
      return;
    }

    // Strict sequential queue: if Whisper is busy, just mark and skip
    if (_isWhisperBusy) {
      _pendingChunk = true;
      return;
    }

    _chunkIndex++;
    _isProcessing = true;
    _debugChunksSent = _chunkIndex;
    _hasActiveSpeech = false;
    _speechStartTime = null;
    _lastSpeechTime = null;
    notifyListeners();

    _audio.nextWavPath().then((path) {
      _currentChunkPath = path;
      _audio.startRecording(path).then((_) {
        // After 1.6 seconds (or early silence), stop & process
        _chunkTimer?.cancel();
        _chunkTimer = Timer(
          const Duration(milliseconds: _chunkDurationMs),
          () {
            _hasActiveSpeech = false;
            if (_currentChunkPath.isNotEmpty) {
              _stopAndProcessChunk(_currentChunkPath);
            }
          },
        );
      }).catchError((e) {
        _debugLastError = 'start chunk #$_chunkIndex: $e';
        _isProcessing = false;
        _currentChunkPath = '';
        notifyListeners();
      });
    });
  }

  /// Stop current chunk recording, transcribe, APPEND text to
  /// [_currentTranscription] immediately (live words), then start next chunk.
  /// Uses strict sequential queue: no parallel transcribes.
  /// Does NOT translate here — translation happens after final silence (650 ms).
  Future<void> _stopAndProcessChunk(String wavPath) async {
    try {
      // Prevent double-processing
      _chunkTimer?.cancel();
      _chunkTimer = null;
      _currentChunkPath = '';

      // Stop the WAV recording → file is ready on disk
      await _audio.stopRecording();

      _isProcessing = true;
      _isWhisperBusy = true;
      notifyListeners();

      // Verify file exists and has data
      final file = File(wavPath);
      final fileSizeKB = (await file.length()) ~/ 1024;
      if (!await file.exists() || fileSizeKB < 1) {
        _debugLastError = 'chunk #$_chunkIndex: empty WAV ($fileSizeKB KB)';
        _isWhisperBusy = false;
        _isProcessing = false;
        _maybeStartPendingChunk();
        return;
      }

      // Transcribe with 15-second timeout.
      // Provide a Cyrillic initialPrompt when device language is Russian
      // to prevent the tiny model from transcribing Cyrillic as Latin letters.
      final String? whisperPrompt;
      if (AppLanguages.deviceLanguageCode == 'ru') {
        whisperPrompt = 'Здравствуйте'; // Cyrillic script hint
      } else {
        whisperPrompt = null;
      }
      final result = await _whisper.transcribe(wavPath,
              initialPrompt: whisperPrompt)
          .timeout(const Duration(seconds: 15));

      if (result == null) {
        _debugWhisperRaw = 'null (wav: ${fileSizeKB}KB)';
        _debugLastError = 'chunk #$_chunkIndex: whisper returned null';
      } else {
        _debugWhisperRaw = result.text.length > 25
            ? result.text.substring(0, 25)
            : result.text;

        if (result.text.isNotEmpty) {
          _pendingChunk = false; // got meaningful text, reset pending

          // ── LIVE UPDATE: APPEND recognized words to current transcription ──
          _currentDetectedLanguage = result.detectedLanguage;
          _chunkTexts.add(result.text);
          _currentTranscription = _chunkTexts.join(' ');
          _isInterim = true; // still interim until final silence
          _hasUnfinalizedText = true;
          notifyListeners(); // ← USER SEES WORDS IMMEDIATELY!
        }
      }

      // Clean up WAV file
      try { await file.delete(); } catch (_) {}
    } on TimeoutException {
      _debugWhisperRaw = '(timeout)';
      _debugLastError = 'chunk #$_chunkIndex: whisper timeout (>15s)';
    } catch (e) {
      _debugWhisperRaw = '(error)';
      _debugLastError = 'chunk #$_chunkIndex: $e';
      debugPrint('Chunk error: $e');
    }

    _isWhisperBusy = false;
    _isProcessing = false;
    notifyListeners();

    // Start next chunk if still recording (respects sequential queue)
    if (_isRecording) {
      _maybeStartPendingChunk();
    }

    // Begin final silence timer: after enough silence, the full phrase
    // will be translated. This timer is cancelled if speech resumes.
    _startFinalSilenceTimer();
  }

  /// Start (or restart) the 650 ms final-silence timer.
  /// When it fires, the full accumulated phrase is translated.
  void _startFinalSilenceTimer() {
    _finalSilenceTimer?.cancel();
    _finalSilenceTimer = Timer(
      const Duration(milliseconds: _finalSilenceMs),
      () {
        if (_hasUnfinalizedText && !_isFinalizing && !_isWhisperBusy) {
          _finalizeFullPhrase();
        }
      },
    );
  }

  /// Translate the full accumulated phrase and speak via TTS.
  /// Called after 650 ms of silence following the last chunk.
  Future<void> _finalizeFullPhrase() async {
    if (_isFinalizing || _currentTranscription.isEmpty) return;
    _isFinalizing = true;
    _isTranslating = true;
    _isInterim = false; // mark as final
    _hasUnfinalizedText = false;
    notifyListeners();

    try {
      final text = _currentTranscription;
      final detectedLang = _currentDetectedLanguage;
      final actualTarget = _getTranslationTarget(detectedLang);

      if (detectedLang != actualTarget) {
        // Small delay so UI shows transcription before translation starts
        await Future.delayed(const Duration(milliseconds: 50));
        final translated = await _translation.translate(
          text: text,
          sourceLanguage: detectedLang,
          targetLanguage: actualTarget,
        );
        _currentTranslation = translated;

        // TTS: speak the translation
        if (_tts.isEnabled && translated.isNotEmpty) {
          _tts.speak(translated, actualTarget);
        }
      } else {
        _currentTranslation = '';
        // TTS: speak the original text
        if (_tts.isEnabled && text.isNotEmpty) {
          _tts.speak(text, detectedLang);
        }
      }

      _results.add(TranscriptionResult(
        text: text,
        detectedLanguage: detectedLang,
        translation: _currentTranslation.isNotEmpty ? _currentTranslation : null,
      ));
    } catch (e) {
      debugPrint('Finalise phrase error: $e');
    }

    _isTranslating = false;
    _isFinalizing = false;
    notifyListeners();
  }

  /// If a chunk was queued while Whisper was busy, start it now.
  void _maybeStartPendingChunk() {
    if (_pendingChunk && !_isWhisperBusy && !_isTtsSpeaking) {
      _pendingChunk = false;
      _startNextChunk();
    }
  }

  Future<void> pauseRecording() async {
    _isPaused = !_isPaused;
    if (_isPaused) {
      _chunkTimer?.cancel();
      _chunkTimer = null;
      _finalSilenceTimer?.cancel();
      _finalSilenceTimer = null;
      if (_currentChunkPath.isNotEmpty) {
        await _audio.stopRecording();
      }
      _currentChunkPath = '';
      _isProcessing = false;
    } else {
      // Resume: start a fresh chunk
      _startNextChunk();
    }
    notifyListeners();
  }

  Future<void> stopRecording() async {
    // Finalise any remaining pending text
    if (_hasUnfinalizedText && _currentTranscription.isNotEmpty && !_isFinalizing) {
      await _finalizeFullPhrase();
    }

    _isRecording = false;
    _isPaused = false;
    _isInterim = false;
    _chunkTimer?.cancel();
    _chunkTimer = null;
    _finalSilenceTimer?.cancel();
    _finalSilenceTimer = null;
    _currentChunkPath = '';
    _amplitudeTimer?.cancel();
    _amplitudeTimer = null;
    if (_audio.isRecording) {
      await _audio.stopRecording();
    }
    _isProcessing = false;
    _isWhisperBusy = false;
    _isFinalizing = false;
    _pendingChunk = false;
    _hasActiveSpeech = false;
    _speechStartTime = null;
    _lastSpeechTime = null;
    notifyListeners();
  }

  Future<void> activatePro() async {
    await _subscription.activatePro();
    _isPro = true;
    _remainingFreeSeconds = -1;
    notifyListeners();
  }

  @override
  void dispose() {
    _chunkTimer?.cancel();
    _finalSilenceTimer?.cancel();
    _amplitudeTimer?.cancel();
    _audio.dispose();
    _whisper.release();
    _translation.dispose();
    _tts.dispose();
    super.dispose();
  }
}