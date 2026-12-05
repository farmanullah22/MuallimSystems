import 'dart:math' as math;
import 'package:flutter/material.dart';

class GoldenLightTrailPainter extends CustomPainter {
  GoldenLightTrailPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    _drawTrail(
      canvas,
      size,
      color: const Color(0xFFE6B85C),
      baseY: size.height * 0.28,
      amplitude: size.height * 0.06,
      phase: progress * math.pi * 2,
      stroke: 1.2,
      opacity: 0.10,
    );
    _drawTrail(
      canvas,
      size,
      color: const Color(0xFFC9963E),
      baseY: size.height * 0.72,
      amplitude: size.height * 0.05,
      phase: progress * math.pi * 2 + 1.8,
      stroke: 1.0,
      opacity: 0.07,
    );
    _drawTrail(
      canvas,
      size,
      color: const Color(0xFFF4D58A),
      baseY: size.height * 0.48,
      amplitude: size.height * 0.035,
      phase: -progress * math.pi * 1.6,
      stroke: 0.8,
      opacity: 0.05,
    );
  }

  void _drawTrail(
    Canvas canvas,
    Size size, {
    required Color color,
    required double baseY,
    required double amplitude,
    required double phase,
    required double stroke,
    required double opacity,
  }) {
    final path = Path();
    for (double x = -20; x <= size.width + 20; x += 4) {
      final t = x / size.width;
      final y = baseY + math.sin(t * math.pi * 2 + phase) * amplitude + math.cos(t * math.pi * 3.2 + phase * 0.7) * amplitude * 0.35;
      if (x == -20) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          color.withValues(alpha: opacity),
          color.withValues(alpha: opacity * 1.4),
          color.withValues(alpha: opacity),
          Colors.transparent,
        ],
        stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant GoldenLightTrailPainter old) => old.progress != progress;
}
