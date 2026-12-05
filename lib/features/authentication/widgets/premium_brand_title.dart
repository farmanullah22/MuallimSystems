import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';

class PremiumBrandTitle extends StatelessWidget {
  const PremiumBrandTitle({super.key, this.animate = true});

  final bool animate;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            colors: [AppColors.lightGold, AppColors.primaryGold, AppColors.secondaryGold],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(r),
          child: const Text(
            'MUALLIM GROUP',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 4.0,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          AppStrings.tagline,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12,
            fontWeight: FontWeight.w400,
            letterSpacing: 1.6,
          ),
        ),
      ],
    );

    if (!animate) return content;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOut,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 10), child: child),
      ),
      child: content,
    );
  }
}
