import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routing/app_router.dart';
import '../../../data/auth/auth_notifier.dart';
import '../widgets/muallim_logo.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _glow;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _nameOpacity;
  late final Animation<double> _taglineOpacity;
  Timer? _navTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
    _glow = CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.45, curve: Curves.easeOut));
    _logoOpacity = CurvedAnimation(parent: _controller, curve: const Interval(0.15, 0.55, curve: Curves.easeOut));
    _logoScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.15, 0.60, curve: Curves.easeOutCubic)),
    );
    _nameOpacity = CurvedAnimation(parent: _controller, curve: const Interval(0.45, 0.72, curve: Curves.easeOut));
    _taglineOpacity = CurvedAnimation(parent: _controller, curve: const Interval(0.62, 0.88, curve: Curves.easeOut));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _controller.value = 1;
      _scheduleNav(const Duration(milliseconds: 700));
    } else {
      _controller.forward();
      _scheduleNav(const Duration(milliseconds: 2800));
    }
  }

  void _scheduleNav(Duration delay) {
    _navTimer?.cancel();
    _navTimer = Timer(delay, _goNext);
  }

  void _goNext() {
    if (!mounted || _navigated) return;
    _navigated = true;
    final auth = ref.read(authStateProvider);
    if (auth.isAuthenticated) {
      context.go(AppRoutes.home);
    } else if (auth.needsSetup) {
      context.go(AppRoutes.setup);
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.backgroundSheen,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = _controller.value * 3.14159 * 2;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: Opacity(
                          opacity: _glow.value * 0.10,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: const Alignment(0, -0.08),
                                radius: 0.9,
                                colors: [
                                  AppColors.primaryGold.withValues(alpha: 0.14),
                                  AppColors.primaryGold.withValues(alpha: 0.02),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.40, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: -100 + math.sin(t * 0.5) * 20,
                        left: -60 + math.cos(t * 0.4) * 20,
                        child: Opacity(
                          opacity: 0.06 * _glow.value,
                          child: Container(
                            width: 260,
                            height: 260,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  AppColors.lightGold.withValues(alpha: 0.35),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -80 + math.cos(t * 0.3) * 15,
                        right: -40 + math.sin(t * 0.4) * 15,
                        child: Opacity(
                          opacity: 0.05 * _glow.value,
                          child: Container(
                            width: 200,
                            height: 200,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  AppColors.secondaryGold.withValues(alpha: 0.30),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FadeTransition(
                      opacity: _logoOpacity,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: MuallimLogo(size: 120, padding: 16, borderOpacity: 0.40),
                      ),
                    ),
                    const SizedBox(height: 32),
                    FadeTransition(
                      opacity: _nameOpacity,
                      child: ShaderMask(
                        shaderCallback: (r) => const LinearGradient(
                          colors: [AppColors.lightGold, AppColors.primaryGold, AppColors.secondaryGold],
                        ).createShader(r),
                        child: const Text(
                          'MUALLIM GROUP',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 3.0,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FadeTransition(
                      opacity: _taglineOpacity,
                      child: const Text(
                        AppStrings.tagline,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 1.8,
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
    );
  }
}
