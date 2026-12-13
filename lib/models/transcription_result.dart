/// Result of a single transcription segment
class TranscriptionResult {
  final String text;
  final String detectedLanguage; // BCP-47 code from Whisper
  final String? translation; // Translated text (if language differs from target)
  final double durationSeconds; // Audio duration processed

  const TranscriptionResult({
    required this.text,
    required this.detectedLanguage,
    this.translation,
    this.durationSeconds = 0,
  });

  bool get hasTranslation => translation != null && translation!.isNotEmpty;

  @override
  String toString() =>
      '[$detectedLanguage] $text${hasTranslation ? ' → $translation' : ''}';
}