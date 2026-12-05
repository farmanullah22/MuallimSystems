import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_shadows.dart';

class GoldGradientButton extends StatefulWidget {
  const GoldGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  State<GoldGradientButton> createState() => _GoldGradientButtonState();
}

class _GoldGradientButtonState extends State<GoldGradientButton> with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !MediaQuery.of(context).disableAnimations) {
        Future<void>.delayed(const Duration(milliseconds: 700), () {
          if (mounted) _shimmer.forward(from: 0);
        });
      }
    });
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: _enabled ? 1 : 0.55,
      child: AnimatedScale(
        scale: _pressed && _enabled ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
            gradient: _enabled ? AppColors.goldGradient : null,
            color: _enabled ? null : AppColors.elevatedCard,
            boxShadow: _enabled ? AppShadows.goldGlow(alpha: 0.14) : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _enabled ? widget.onPressed : null,
              onHighlightChanged: (v) => setState(() => _pressed = v),
              borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
              splashColor: Colors.white.withValues(alpha: 0.10),
              highlightColor: Colors.transparent,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_enabled)
                      AnimatedBuilder(
                        animation: _shimmer,
                        builder: (context, _) {
                          if (_shimmer.value == 0 || _shimmer.value == 1) return const SizedBox.shrink();
                          return Positioned.fill(
                            child: Transform.translate(
                              offset: Offset((_shimmer.value * 2 - 0.5) * 400 - 100, 0),
                              child: Transform.rotate(
                                angle: -0.35,
                                child: Container(
                                  width: 60,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: 0.0),
                                        Colors.white.withValues(alpha: 0.22),
                                        Colors.white.withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    widget.isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.primaryText,
                            ),
                          )
                        : Text(
                            widget.label,
                            style: const TextStyle(
                              color: Color(0xFF1A1405),
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
