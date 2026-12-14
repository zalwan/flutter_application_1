import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Ring progress Pomodoro dengan [CustomPainter]:
/// arc berujung bulat + titik penanda di ujung arc.
/// Nilai dihaluskan oleh [TweenAnimationBuilder] di pemanggilnya.
class ProgressRingPainter extends CustomPainter {
  ProgressRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    this.strokeWidth = 14,
  });

  /// 1.0 = penuh (sesi baru), 0.0 = habis.
  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - strokeWidth;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color;
    final sweep = progress * math.pi * 2;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);

    // Titik di ujung arc (tidak digambar saat ring penuh/kosong).
    if (progress > 0.01 && progress < 0.99) {
      final angle = -math.pi / 2 + sweep;
      final dot = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas.drawCircle(dot, strokeWidth * 0.72, Paint()..color = color);
      canvas.drawCircle(
        dot,
        strokeWidth * 0.34,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(covariant ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
