import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_shadows.dart';

class MuallimLogo extends StatelessWidget {
  const MuallimLogo({super.key, this.size = 72, this.padding = 10, this.borderOpacity = 0.35});

  final double size;
  final double padding;
  final double borderOpacity;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.cardRadiusSm),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadiusSm),
            gradient: const LinearGradient(
              colors: [Color(0xFFF8F1E1), Color(0xFFE6D2A6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: AppColors.primaryGold.withValues(alpha: borderOpacity),
              width: 1.2,
            ),
            boxShadow: AppShadows.goldGlow(alpha: 0.14),
          ),
          child: Padding(
            padding: EdgeInsets.all(padding),
            child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
