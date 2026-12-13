import 'package:path_provider/path_provider.dart' as pp;
import 'package:record/record.dart';

/// Service for capturing audio from microphone.
///
/// Uses [AudioEncoder.wav] to write directly to WAV files on disk.
/// This avoids the Android issue where stream-based PCM collection
/// doesn't populate until [stop()] is called.
///
/// Each call to [startRecording] / [stopRecording] produces a complete,
/// valid WAV file that whisper_ggml can consume directly.
class AudioService {
  static AudioService? _instance;
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;

  // ── Amplitude smoothing ──
  double _smoothedAmplitude = 0.0;
  static const double _smoothingFactor = 0.65;

  AudioService._();

  static AudioService getInstance() {
    _instance ??= AudioService._();
    return _instance!;
  }

  bool get isRecording => _isRecording;

  /// Check and request microphone permission
  Future<bool> hasPermission() async {
    return await _recorder.hasPermission();
  }

  /// Start recording directly to a WAV file at [path].
  /// Uses 16 kHz mono WAV format (via [AudioEncoder.wav]).
  Future<void> startRecording(String path) async {
    if (_isRecording) return;
    _isRecording = true;
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        numChannels: 1,
        sampleRate: 16000,
      ),
      path: path,
    );
  }

  /// Stop recording and finalize the WAV file on disk.
  Future<void> stopRecording() async {
    _isRecording = false;
    await _recorder.stop();
  }

  /// Generate a unique temporary WAV file path.
  Future<String> nextWavPath() async {
    final tempDir = await pp.getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    return '${tempDir.path}/chunk_$ts.wav';
  }

  /// Poll current microphone amplitude from the recorder with smoothing.
  /// Range: -65 dB to 0 dB mapped to 0..100%, with exponential smoothing.
  Future<double> getAmplitudePercent() async {
    try {
      final amp = await _recorder.getAmplitude();
      // amp.current is in dBFS (typically -65 .. 0 on most devices)
      // Map [-65, 0] dB linearly to [0, 100] %
      const double dbMin = -65.0;
      const double dbMax = 0.0;
      final double clamped = amp.current.clamp(dbMin, dbMax);
      final rawPct = ((clamped - dbMin) / (dbMax - dbMin) * 100.0);
      // Exponential smoothing (low-pass filter)
      _smoothedAmplitude = _smoothedAmplitude +
          _smoothingFactor * (rawPct - _smoothedAmplitude);
      return _smoothedAmplitude;
    } catch (_) {
      return _smoothedAmplitude;
    }
  }

  /// Release recorder resources
  void dispose() {
    _recorder.dispose();
  }
}