import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_shadows.dart';

enum MuallimCardVariant { standard, elevated, hero, outline, subtle }

/// Base surface for the product. Cards are hairline-bordered, softly shadowed
/// and gently lift on hover so the desktop experience feels alive.
class MuallimCard extends StatefulWidget {
  const MuallimCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.gradient,
    this.borderColor,
    this.backgroundColor,
    this.variant = MuallimCardVariant.standard,
    this.radius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? borderColor;
  final Color? backgroundColor;
  final MuallimCardVariant variant;
  final double? radius;

  @override
  State<MuallimCard> createState() => _MuallimCardState();
}

class _MuallimCardState extends State<MuallimCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.radius ?? AppSpacing.cardRadius;
    final resolvedGradient = widget.gradient ?? (widget.variant == MuallimCardVariant.hero ? AppColors.heroGradient : null);
    final bg = widget.backgroundColor ??
        switch (widget.variant) {
          MuallimCardVariant.standard => AppColors.cardBackground,
          MuallimCardVariant.elevated => AppColors.elevatedCard,
          MuallimCardVariant.hero => null,
          MuallimCardVariant.outline => Colors.transparent,
          MuallimCardVariant.subtle => AppColors.surfaceSubtle,
        };
    final border = widget.borderColor ??
        switch (widget.variant) {
          MuallimCardVariant.hero => AppColors.primaryGold.withValues(alpha: 0.28),
          MuallimCardVariant.outline => AppColors.border,
          _ => AppColors.borderSoft,
        };
    final baseShadows = switch (widget.variant) {
      MuallimCardVariant.elevated || MuallimCardVariant.hero => AppShadows.card,
      _ => const <BoxShadow>[],
    };
    final interactive = widget.onTap != null;

    final decoration = BoxDecoration(
      color: resolvedGradient == null ? bg : null,
      gradient: resolvedGradient,
      borderRadius: BorderRadius.circular(r),
      border: Border.all(color: border),
    );

    final shadows = interactive && _hovered
        ? [
            ...baseShadows,
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ]
        : baseShadows;

    return MouseRegion(
      cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: interactive ? (_) => setState(() => _hovered = true) : null,
      onExit: interactive ? (_) => setState(() => _hovered = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 190),
        curve: Curves.easeOut,
        transform: interactive && _hovered ? Matrix4.translationValues(0, -2, 0) : Matrix4.identity(),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(r),
          boxShadow: shadows,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(r),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: decoration,
            child: interactive
                ? InkWell(
                    onTap: widget.onTap,
                    splashColor: AppColors.primaryGold.withValues(alpha: 0.06),
                    highlightColor: AppColors.primaryGold.withValues(alpha: 0.035),
                    child: Padding(padding: widget.padding, child: widget.child),
                  )
                : Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}
