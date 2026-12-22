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

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _ambientController;
  late final Animation<double> _glow;
  late final Animation<double> _ringScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _shimmer;
  late final Animation<double> _nameOpacity;
  late final Animation<Offset> _nameSlide;
  late final Animation<double> _dividerWidth;
  late final Animation<double> _taglineOpacity;
  late final Animation<double> _pillsOpacity;
  late final Animation<double> _progressValue;
  Timer? _navTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6000),
    );

    _glow = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _ringScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.05, 0.65, curve: Curves.easeOutCubic),
      ),
    );
    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.12, 0.48, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.12, 0.56, curve: Curves.easeOutBack),
      ),
    );
    _shimmer = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.38, 0.72, curve: Curves.easeInOut),
    );
    _nameOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.38, 0.68, curve: Curves.easeOut),
    );
    _nameSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.38, 0.68, curve: Curves.easeOutCubic),
      ),
    );
    _dividerWidth = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.48, 0.76, curve: Curves.easeOutCubic),
    );
    _taglineOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.56, 0.82, curve: Curves.easeOut),
    );
    _pillsOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.68, 0.92, curve: Curves.easeOut),
    );
    _progressValue = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.98, curve: Curves.easeInOutCubic),
    );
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
      _ambientController.repeat();
      _controller.forward();
      _scheduleNav(const Duration(milliseconds: 3000));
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
      context.go(auth.activePortal.route);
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
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_controller.value >= 0.45) _goNext();
        },
        child: Container(
          decoration: const BoxDecoration(
            gradient: AppColors.backgroundSheen,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_controller, _ambientController]),
                  builder: (context, _) {
                    final t = _ambientController.value * math.pi * 2;
                    return CustomPaint(
                      painter: _SplashBackdropPainter(
                        glow: _glow.value,
                        ringScale: _ringScale.value,
                        phase: t,
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 22, 28, 0),
                      child: FadeTransition(
                        opacity: _nameOpacity,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _CornerTag(label: 'PRIVATE SUITE'),
                            _CornerTag(label: '2026 EDITION'),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: AnimatedBuilder(
                            animation: Listenable.merge([_controller, _ambientController]),
                            builder: (context, _) {
                              final orbit = _ambientController.value * math.pi * 2;
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Opacity(
                                    opacity: _logoOpacity.value,
                                    child: Transform.scale(
                                      scale: _logoScale.value,
                                      child: SizedBox(
                                        width: 184,
                                        height: 184,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Transform.rotate(
                                              angle: orbit,
                                              child: Transform.scale(
                                                scale: _ringScale.value,
                                                child: Container(
                                                  width: 174,
                                                  height: 174,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: AppColors.primaryGold.withValues(alpha: 0.20 * _glow.value),
                                                      width: 1,
                                                    ),
                                                  ),
                                                  child: Align(
                                                    alignment: Alignment.topCenter,
                                                    child: Transform.translate(
                                                      offset: const Offset(0, -3.5),
                                                      child: Container(
                                                        width: 7,
                                                        height: 7,
                                                        decoration: BoxDecoration(
                                                          shape: BoxShape.circle,
                                                          color: AppColors.brightGold,
                                                          boxShadow: [
                                                            BoxShadow(
                                                              color: AppColors.primaryGold.withValues(alpha: 0.7),
                                                              blurRadius: 8,
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Transform.rotate(
                                              angle: -orbit * 0.6,
                                              child: Container(
                                                width: 148,
                                                height: 148,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: AppColors.primaryGold.withValues(alpha: 0.12 * _glow.value),
                                                    width: 1,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Stack(
                                              children: [
                                                const MuallimLogo(
                                                  size: 118,
                                                  padding: 16,
                                                  borderOpacity: 0.48,
                                                ),
                                                if (_shimmer.value > 0 && _shimmer.value < 1)
                                                  Positioned.fill(
                                                    child: ClipRRect(
                                                      borderRadius: BorderRadius.circular(18),
                                                      child: Transform.translate(
                                                        offset: Offset(220 * _shimmer.value - 110, 0),
                                                        child: Transform.rotate(
                                                          angle: -math.pi / 6,
                                                          child: Container(
                                                            width: 48,
                                                            decoration: BoxDecoration(
                                                              gradient: LinearGradient(
                                                                colors: [
                                                                  Colors.transparent,
                                                                  AppColors.lightGold.withValues(alpha: 0.0),
                                                                  AppColors.lightGold.withValues(alpha: 0.28),
                                                                  Colors.transparent,
                                                                ],
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 28),
                                  SlideTransition(
                                    position: _nameSlide,
                                    child: FadeTransition(
                                      opacity: _nameOpacity,
                                      child: ShaderMask(
                                        shaderCallback: (r) => const LinearGradient(
                                          colors: [
                                            AppColors.lightGold,
                                            AppColors.primaryGold,
                                            AppColors.secondaryGold,
                                          ],
                                        ).createShader(r),
                                        child: const Text(
                                          'MUALLIM GROUP',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 32,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 3.4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Container(
                                    width: 140 * _dividerWidth.value,
                                    height: 1.5,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.transparent,
                                          AppColors.primaryGold.withValues(alpha: 0.85),
                                          Colors.transparent,
                                        ],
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
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 2.0,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 26),
                                  FadeTransition(
                                    opacity: _pillsOpacity,
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: const [
                                        _ModulePill(icon: Icons.account_balance_wallet_outlined, label: 'Personal'),
                                        _ModulePill(icon: Icons.business_center_outlined, label: 'Muallim Systems'),
                                        _ModulePill(icon: Icons.directions_car_outlined, label: 'Muallim Trading'),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 0, 32, 28),
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final pct = (_progressValue.value * 100).round();
                          final stage = pct < 35
                              ? 'Initializing encrypted vault...'
                              : pct < 75
                                  ? 'Loading financial workspaces...'
                                  : 'Ready';
                          return ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 280),
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: _progressValue.value,
                                    minHeight: 3,
                                    backgroundColor: AppColors.elevatedCard,
                                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryGold),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  stage,
                                  style: const TextStyle(
                                    color: AppColors.mutedText,
                                    fontSize: 11,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CornerTag extends StatelessWidget {
  const _CornerTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.softGoldBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.deepGold,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

class _ModulePill extends StatelessWidget {
  const _ModulePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.cardBackground.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primaryGold),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashBackdropPainter extends CustomPainter {
  const _SplashBackdropPainter({
    required this.glow,
    required this.ringScale,
    required this.phase,
  });

  final double glow;
  final double ringScale;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.45);
    final maxRadius = math.max(size.width, size.height) * 0.55;

    final radialPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.primaryGold.withValues(alpha: 0.14 * glow),
          AppColors.primaryGold.withValues(alpha: 0.03 * glow),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: maxRadius));
    canvas.drawCircle(center, maxRadius, radialPaint);

    final gridPaint = Paint()
      ..color = AppColors.primaryGold.withValues(alpha: 0.025 * glow)
      ..strokeWidth = 1;
    const step = 48.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final orb1 = Offset(
      size.width * 0.18 + math.cos(phase * 0.6) * 18,
      size.height * 0.22 + math.sin(phase * 0.5) * 18,
    );
    final orb2 = Offset(
      size.width * 0.82 + math.sin(phase * 0.4) * 16,
      size.height * 0.78 + math.cos(phase * 0.5) * 16,
    );

    final orbPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.lightGold.withValues(alpha: 0.08 * glow),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: orb1, radius: 140));
    canvas.drawCircle(orb1, 140, orbPaint);

    final orb2Paint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.secondaryGold.withValues(alpha: 0.07 * glow),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: orb2, radius: 160));
    canvas.drawCircle(orb2, 160, orb2Paint);
  }

  @override
  bool shouldRepaint(covariant _SplashBackdropPainter oldDelegate) =>
      oldDelegate.glow != glow ||
      oldDelegate.ringScale != ringScale ||
      oldDelegate.phase != phase;
}
