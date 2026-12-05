import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class BiometricLoginButton extends StatelessWidget {
  const BiometricLoginButton({
    super.key,
    required this.onPressed,
    this.supported = true,
  });

  final VoidCallback onPressed;
  final bool supported;

  @override
  Widget build(BuildContext context) {
    if (!supported) return const SizedBox.shrink();
    return Column(
      children: [
        const Row(
          children: [
            Expanded(child: Divider(color: AppColors.border)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('or', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
            ),
            Expanded(child: Divider(color: AppColors.border)),
          ],
        ),
        const SizedBox(height: 16),
        InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.cardBackground,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(Icons.fingerprint, color: AppColors.primaryGold, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        const Text('Use biometrics', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
      ],
    );
  }
}
