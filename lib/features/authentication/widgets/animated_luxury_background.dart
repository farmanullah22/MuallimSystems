import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class LuxuryParticle {
  LuxuryParticle({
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

  factory LuxuryParticle.random(math.Random r) {
    return LuxuryParticle(
      x: r.nextDouble(),
      y: r.nextDouble(),
      radius: 0.8 + r.nextDouble() * 2.5,
      speedX: (r.nextDouble() - 0.5) * 0.010,
      speedY: -0.003 - r.nextDouble() * 0.010,
      opacity: 0.06 + r.nextDouble() * 0.18,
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

class LuxuryParticlePainter extends CustomPainter {
  LuxuryParticlePainter({required this.particles, required this.time});

  final List<LuxuryParticle> particles;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final twinkle = 0.55 + 0.45 * math.sin(time * 1.0 + p.phase);
      final alpha = (p.opacity * twinkle).clamp(0.0, 1.0);
      final center = Offset(p.x * size.width, p.y * size.height);
      final paint = Paint()
        ..color = AppColors.primaryGold.withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.0);
      canvas.drawCircle(center, p.radius, paint);
      if (p.radius > 1.8) {
        final glow = Paint()
          ..color = AppColors.lightGold.withValues(alpha: alpha * 0.20)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
        canvas.drawCircle(center, p.radius * 2.0, glow);
      }
    }
  }

  @override
  bool shouldRepaint(covariant LuxuryParticlePainter old) => true;
}

class LuxuryLightTrailPainter extends CustomPainter {
  LuxuryLightTrailPainter({required this.progress});

  final double progress;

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
      final y = baseY +
          math.sin(t * math.pi * 2 + phase) * amplitude +
          math.cos(t * math.pi * 3.2 + phase * 0.7) * amplitude * 0.35;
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
  void paint(Canvas canvas, Size size) {
    _drawTrail(
      canvas,
      size,
      color: AppColors.primaryGold,
      baseY: size.height * 0.25,
      amplitude: size.height * 0.045,
      phase: progress * math.pi * 2,
      stroke: 1.0,
      opacity: 0.06,
    );
    _drawTrail(
      canvas,
      size,
      color: AppColors.secondaryGold,
      baseY: size.height * 0.70,
      amplitude: size.height * 0.04,
      phase: progress * math.pi * 2 + 1.8,
      stroke: 0.8,
      opacity: 0.05,
    );
    _drawTrail(
      canvas,
      size,
      color: AppColors.lightGold,
      baseY: size.height * 0.50,
      amplitude: size.height * 0.03,
      phase: -progress * math.pi * 1.4,
      stroke: 0.6,
      opacity: 0.04,
    );
  }

  @override
  bool shouldRepaint(covariant LuxuryLightTrailPainter old) => old.progress != progress;
}

class AmbientLuxuryGlow extends StatelessWidget {
  const AmbientLuxuryGlow({super.key, required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value * math.pi * 2;
        final dx1 = math.sin(t * 0.7) * 0.08;
        final dy1 = math.cos(t * 0.5) * 0.04;
        final dx2 = math.cos(t * 0.6) * 0.06;
        final dy2 = math.sin(t * 0.4) * 0.05;
        return Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.1 + dx1, -0.35 + dy1),
                    radius: 0.9,
                    colors: [
                      AppColors.primaryGold.withValues(alpha: 0.08),
                      AppColors.primaryGold.withValues(alpha: 0.02),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.6 + dx2, 0.65 + dy2),
                    radius: 0.8,
                    colors: [
                      AppColors.secondaryGold.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 1.0],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.0, -0.05 + math.sin(t * 0.3) * 0.03),
                    radius: 0.55,
                    colors: [
                      AppColors.lightGold.withValues(alpha: 0.04),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 1.0],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class AnimatedLuxuryWhiteBackground extends StatefulWidget {
  const AnimatedLuxuryWhiteBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AnimatedLuxuryWhiteBackground> createState() => _AnimatedLuxuryWhiteBackgroundState();
}

class _AnimatedLuxuryWhiteBackgroundState extends State<AnimatedLuxuryWhiteBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<LuxuryParticle> _particles;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
    final r = math.Random(7);
    _particles = List.generate(18, (_) => LuxuryParticle.random(r));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (_reduceMotion) {
        _controller.stop();
      } else {
        _controller.repeat();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primaryBackground,
      child: Stack(
        children: [
          AmbientLuxuryGlow(animation: _controller),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                if (!_reduceMotion) {
                  for (final p in _particles) {
                    p.advance(0.016);
                  }
                }
                return CustomPaint(
                  painter: LuxuryLightTrailPainter(progress: _controller.value),
                );
              },
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: LuxuryParticlePainter(particles: _particles, time: _controller.value * 18),
                );
              },
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.02),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.06),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          Positioned.fill(child: widget.child),
        ],
      ),
    );
  }
}
