import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// One of the hero metrics shown along the bottom of a [PremiumHeroCard].
class PremiumHeroMetric extends StatelessWidget {
  const PremiumHeroMetric({
    super.key,
    required this.label,
    required this.value,
    this.accent = AppColors.primaryGold,
    this.icon,
  });

  final String label;
  final String value;
  final Color accent;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.075)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: accent),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.onInkMuted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: accent,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The signature deep-ink statement panel used at the top of every dashboard.
///
/// It deliberately uses an ink background with warm gold details (instead of
/// gold-on-gold) so large balances keep strong, accessible contrast.
class PremiumHeroCard extends StatelessWidget {
  const PremiumHeroCard({
    super.key,
    required this.label,
    required this.value,
    this.icon = Icons.insights_rounded,
    this.badge,
    this.caption,
    this.footer = const [],
    this.trailing,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? badge;
  final String? caption;
  final List<Widget> footer;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(decoration: const BoxDecoration(gradient: AppColors.inkGradient)),
          ),
          Positioned(
            right: -80,
            top: -110,
            child: _Orb(size: 280, color: AppColors.primaryGold.withValues(alpha: 0.22)),
          ),
          Positioned(
            left: -90,
            bottom: -140,
            child: _Orb(size: 260, color: AppColors.info.withValues(alpha: 0.10)),
          ),
          Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: const _HeroGridPainter())),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.16)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: AppColors.goldGradient,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryGold.withValues(alpha: 0.30),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Icon(icon, color: const Color(0xFF181204), size: 21),
                    ),
                    const Spacer(),
                    if (badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.28)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.success.withValues(alpha: 0.6),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              badge!.toUpperCase(),
                              style: const TextStyle(
                                color: AppColors.lightGold,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (trailing != null) ...[
                      const SizedBox(width: 10),
                      trailing!,
                    ],
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  label.toUpperCase(),
                  style: AppTextStyles.overline.copyWith(color: AppColors.onInkMuted, letterSpacing: 1.7),
                ),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: const TextStyle(
                      color: AppColors.onInk,
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.4,
                      height: 1.05,
                    ),
                  ),
                ),
                if (caption != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    caption!,
                    style: const TextStyle(color: AppColors.onInkMuted, fontSize: 12.5, height: 1.4),
                  ),
                ],
                if (footer.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // On phones, a three-across metric row squeezes labels
                      // like "Trading profit". Use a balanced two-up grid
                      // instead so every label stays legible.
                      if (constraints.maxWidth < 460 && footer.length > 1) {
                        final rows = <Widget>[];
                        for (var i = 0; i < footer.length; i += 2) {
                          final end = i + 2 <= footer.length ? i + 2 : footer.length;
                          final rowItems = footer.sublist(i, end);
                          if (i > 0) rows.add(const SizedBox(height: 8));
                          rows.add(
                            Row(
                              children: [
                                for (var j = 0; j < rowItems.length; j++) ...[
                                  if (j > 0) const SizedBox(width: 8),
                                  Expanded(child: rowItems[j]),
                                ],
                              ],
                            ),
                          );
                        }
                        return Column(children: rows);
                      }
                      return Row(
                        children: [
                          for (var i = 0; i < footer.length; i++) ...[
                            if (i > 0) const SizedBox(width: 10),
                            Expanded(child: footer[i]),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );
  }
}

class _HeroGridPainter extends CustomPainter {
  const _HeroGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primaryGold.withValues(alpha: 0.045)
      ..strokeWidth = 1;

    const step = 34.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HeroGridPainter oldDelegate) => false;
}
