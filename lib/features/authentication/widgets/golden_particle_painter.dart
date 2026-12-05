import 'dart:math' as math;
import 'package:flutter/material.dart';

class GoldenParticle {
  GoldenParticle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speedX,
    required this.speedY,
    required this.opacity,
    required this.phase,
  });

  double x;
  double y;
  final double radius;
  final double speedX;
  final double speedY;
  final double opacity;
  final double phase;

  factory GoldenParticle.random(math.Random r) {
    return GoldenParticle(
      x: r.nextDouble(),
      y: r.nextDouble(),
      radius: 0.6 + r.nextDouble() * 2.2,
      speedX: (r.nextDouble() - 0.5) * 0.012,
      speedY: -0.004 - r.nextDouble() * 0.012,
      opacity: 0.08 + r.nextDouble() * 0.28,
      phase: r.nextDouble() * math.pi * 2,
    );
  }

  void advance(double dt) {
    x += speedX * dt;
    y += speedY * dt;
    if (y < -0.05) {
      y = 1.05;
      x = math.Random().nextDouble();
    }
    if (x < -0.05) x = 1.05;
    if (x > 1.05) x = -0.05;
  }
}

class GoldenParticlePainter extends CustomPainter {
  GoldenParticlePainter({required this.particles, required this.time});

  final List<GoldenParticle> particles;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final twinkle = 0.55 + 0.45 * math.sin(time * 1.2 + p.phase);
      final alpha = (p.opacity * twinkle).clamp(0.0, 1.0);
      final center = Offset(p.x * size.width, p.y * size.height);
      final paint = Paint()
        ..color = const Color(0xFFE6B85C).withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
      canvas.drawCircle(center, p.radius, paint);
      if (p.radius > 1.8) {
        final glow = Paint()
          ..color = const Color(0xFFF4D58A).withValues(alpha: alpha * 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawCircle(center, p.radius * 2.2, glow);
      }
    }
  }

  @override
  bool shouldRepaint(covariant GoldenParticlePainter old) => true;
}
