import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import 'muallim_logo.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const MuallimLogo(size: 76, padding: 10),
        const SizedBox(height: 20),
        ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            colors: [AppColors.lightGold, AppColors.primaryGold, AppColors.secondaryGold],
          ).createShader(r),
          child: const Text(
            'MUALLIM GROUP',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.4,
            ),
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'Welcome Back',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryText,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Sign in to access your business dashboard.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: AppColors.secondaryText,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}
