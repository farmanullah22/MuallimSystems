import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_shadows.dart';

class AnimatedMuallimLogo extends StatefulWidget {
  const AnimatedMuallimLogo({super.key, this.size = 96});

  final double size;

  @override
  State<AnimatedMuallimLogo> createState() => _AnimatedMuallimLogoState();
}

class _AnimatedMuallimLogoState extends State<AnimatedMuallimLogo> with TickerProviderStateMixin {
  late final AnimationController _entrance;
  late final AnimationController _shimmer;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    _shimmer = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
    _fade = CurvedAnimation(parent: _entrance, curve: const Interval(0.0, 0.55, curve: Curves.easeOut));
    _scale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _entrance, curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic)),
    );
    _glow = CurvedAnimation(parent: _entrance, curve: const Interval(0.1, 0.7, curve: Curves.easeOut));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.of(context).disableAnimations;
    if (!_entrance.isAnimating && !_entrance.isCompleted) {
      if (reduce) {
        _entrance.value = 1;
      } else {
        _entrance.forward().then((_) {
          if (mounted && !reduce) _shimmer.forward();
        });
      }
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return AnimatedBuilder(
      animation: Listenable.merge([_entrance, _shimmer]),
      builder: (context, _) {
        return Opacity(
          opacity: _fade.value,
          child: Transform.scale(
            scale: _scale.value,
            child: SizedBox(
              width: size + 48,
              height: size + 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: size + 44,
                    height: size + 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.primaryGold.withValues(alpha: 0.14 * _glow.value),
                          AppColors.primaryGold.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    width: size + 10,
                    height: size + 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.10 * _glow.value)),
                    ),
                  ),
                  Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(size * 0.28),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF8F1E1), Color(0xFFE6D2A6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.35 * _glow.value)),
                      boxShadow: AppShadows.goldGlow(alpha: 0.16),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(size * 0.28),
                      child: Stack(
                        children: [
                          Padding(
                            padding: EdgeInsets.all(size * 0.16),
                            child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
                          ),
                          if (_shimmer.value > 0 && _shimmer.value < 1)
                            Positioned.fill(
                              child: Transform.translate(
                                offset: Offset((size * 2) * _shimmer.value - size, 0),
                                child: Transform.rotate(
                                  angle: -math.pi / 6,
                                  child: Container(
                                    width: size * 0.45,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.transparent,
                                          AppColors.lightGold.withValues(alpha: 0.0),
                                          AppColors.lightGold.withValues(alpha: 0.14),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.0, 0.35, 0.5, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
