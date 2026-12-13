import 'package:material_ui/material_ui.dart';

/// Animated level indicator showing microphone amplitude
class LevelIndicator extends StatelessWidget {
  final double amplitude; // 0.0 – 1.0

  const LevelIndicator({super.key, required this.amplitude});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 36,
      child: CustomPaint(
        painter: _LevelPainter(amplitude: amplitude),
      ),
    );
  }
}

class _LevelPainter extends CustomPainter {
  final double amplitude; // 0.0 – 1.0 (caller sends 0-100%, normalized here)

  _LevelPainter({required this.amplitude});

  /// Map amplitude [0..1] to a colour:
  ///   < 0.60  → green
  ///   0.60–0.85 → yellow → orange
  ///   > 0.85  → orange → red (close shouting into mic)
  static Color _amplitudeToColor(double amp) {
    final a = amp.clamp(0.0, 1.0);
    if (a < 0.60) {
      // Green → Yellow
      return Color.lerp(Colors.green, Colors.yellow, a / 0.60)!;
    } else if (a < 0.85) {
      // Yellow → Orange
      return Color.lerp(Colors.yellow, Colors.orange, (a - 0.60) / 0.25)!;
    } else {
      // Orange → Red
      return Color.lerp(Colors.orange, Colors.red, (a - 0.85) / 0.15)!;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Normalize: the caller sends percentage (0–100), we need 0.0–1.0
    final amp = amplitude / 100.0;

    final paint = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const double minBarHeight = 4;
    const double maxBarHeight = 32;
    const int barCount = 20;
    final barWidth = size.width / barCount;
    const double barSpacing = 2.0;
    final barActualWidth = barWidth - barSpacing;

    for (int i = 0; i < barCount; i++) {
      final normalizedPos = i / barCount;
      final rawHeight = amp > normalizedPos
          ? size.height * (0.3 + 0.7 * (amp - normalizedPos))
          : size.height * 0.15;
      final barHeight = rawHeight.clamp(minBarHeight, maxBarHeight);

      final x = i * barWidth + barSpacing / 2;
      final y = size.height - barHeight;

      // Each bar gets its own colour based on its position in the range
      final barAmp = (i + 1) / barCount; // 0.05, 0.10, … 1.0
      final barColor = _amplitudeToColor(barAmp);

      canvas.drawLine(
        Offset(x, y),
        Offset(x + barActualWidth, y + barHeight),
        paint
          ..color = barColor.withValues(alpha: normalizedPos <= amp ? 1.0 : 0.2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant oldDelegate) =>
      (oldDelegate as _LevelPainter).amplitude != amplitude;
}