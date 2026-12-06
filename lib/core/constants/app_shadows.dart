import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppShadows {
  AppShadows._();

  static List<BoxShadow> get card => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.38),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];

  static List<BoxShadow> get elevated => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.48),
          blurRadius: 34,
          offset: const Offset(0, 16),
        ),
      ];

  static List<BoxShadow> goldGlow({double alpha = 0.16}) => [
        BoxShadow(
          color: AppColors.primaryGold.withValues(alpha: alpha),
          blurRadius: 28,
          offset: const Offset(0, 10),
        ),
      ];

  static List<BoxShadow> get glassShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.42),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: Colors.white.withValues(alpha: 0.035),
          blurRadius: 4,
          offset: const Offset(0, -2),
        ),
      ];
}
