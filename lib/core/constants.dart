/// Core constants for the app
class AppConstants {
  AppConstants._();

  // App info
  static const String appName = 'Live Voice Translator';
  static const String appVersion = '1.0.0';

  // Audio config
  static const int sampleRate = 16000; // 16 kHz
  static const int numChannels = 1; // mono
  static const int bitDepth = 16; // 16-bit

  // VAD (Voice Activity Detection)
  static const double vadThreshold = 0.005; // energy threshold for silence (low for Android 10)
  static const int chunkDurationMs = 4000; // 4 seconds per chunk (was 3s, increased for Whisper to catch whole words)
  static const int minChunkDurationMs = 500; // minimum speech duration

  // Whisper model
  // Must match WhisperModel.tiny from the whisper_ggml package:
  //   modelName='tiny' → expects file 'ggml-tiny.bin'
  //   stored at getApplicationSupportDirectory()
  static const String whisperModelUrl =
      'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-tiny.bin';
  static const String whisperModelFilename = 'ggml-tiny.bin';
  static const String whisperModelLang = 'auto';

  // Old model filename to clean up after switching models
  static const String oldWhisperModelFilename = 'ggml-base.bin';

  // Free tier limit
  static const int freeRecognitionSecondsPerDay = 600; // 10 minutes
  static const String prefKeyIsPro = 'is_pro';
  static const String prefKeyRecognizedSeconds = 'recognized_seconds';
  static const String prefKeyLastResetDate = 'last_reset_date';
  static const String prefKeyTargetLanguage = 'target_language';
  static const String prefKeySourceLanguage = 'source_language';
  static const String prefKeyFirstLaunch = 'first_launch';
  static const String prefKeyDeviceLanguage = 'device_language';

  // TTS
  static const String prefKeyTtsEnabled = 'tts_enabled';

  // Supported languages for translation (ML Kit BCP-47 codes)
  static const List<String> supportedLanguages = [
    'en', // English
    'ru', // Russian
    'de', // German
    'es', // Spanish
    'fr', // French
    'zh', // Chinese
  ];
}