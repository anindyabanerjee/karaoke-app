import 'package:flutter/material.dart';

class WaveformProgress extends StatelessWidget {
  final double progress;
  final Duration duration;
  final Duration position;
  final ValueChanged<Duration> onSeek;

  const WaveformProgress({
    super.key,
    required this.progress,
    required this.duration,
    required this.position,
    required this.onSeek,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (details) {
        final box = context.findRenderObject() as RenderBox;
        final localPos = box.globalToLocal(details.globalPosition);
        final fraction = (localPos.dx / box.size.width).clamp(0.0, 1.0);
        onSeek(Duration(milliseconds: (fraction * duration.inMilliseconds).round()));
      },
      child: SizedBox(
        height: 48,
        child: CustomPaint(
          painter: _WaveformPainter(
            progress: progress,
            activeColor: Theme.of(context).colorScheme.primary,
            inactiveColor: Theme.of(context).colorScheme.primaryContainer,
          ),
          size: const Size(double.infinity, 48),
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color inactiveColor;

  // Deterministic fake waveform bars (real waveform would need audio analysis)
  static final List<double> _bars = List.generate(
    60,
    (i) => 0.2 + 0.7 * (0.5 + 0.5 * _pseudoRandom(i)),
  );

  static double _pseudoRandom(int seed) {
    return ((seed * 1664525 + 1013904223) & 0x7FFFFFFF) / 0x7FFFFFFF;
  }

  _WaveformPainter({
    required this.progress,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = (size.width - _bars.length * 2) / _bars.length;
    final activePaint = Paint()..color = activeColor;
    final inactivePaint = Paint()..color = inactiveColor;

    for (int i = 0; i < _bars.length; i++) {
      final x = i * (barWidth + 2);
      final barHeight = _bars[i] * size.height;
      final y = (size.height - barHeight) / 2;

      final isActive = (i / _bars.length) <= progress;
      final paint = isActive ? activePaint : inactivePaint;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, barWidth, barHeight),
          const Radius.circular(2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) => old.progress != progress;
}
