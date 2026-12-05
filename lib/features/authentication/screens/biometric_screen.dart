import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_router.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class BiometricScreen extends StatefulWidget {
  const BiometricScreen({super.key});
  @override
  State<BiometricScreen> createState() => _BiometricScreenState();
}

class _BiometricScreenState extends State<BiometricScreen> {
  bool _loading = false;
  Future<void> _auth() async {
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _loading = false);
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Biometric Login')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110, height: 110,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.primaryGold.withValues(alpha: 0.12), border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.4))),
              child: const Icon(Icons.fingerprint, size: 56, color: AppColors.primaryGold),
            ),
            const SizedBox(height: 24),
            const Text('Authenticate to Continue', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Use Face ID or fingerprint to securely access Muallim Group.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.secondaryText)),
            const SizedBox(height: 32),
            MuallimGoldButton(label: 'Authenticate', icon: Icons.fingerprint, onPressed: _auth, isLoading: _loading),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: () => context.go(AppRoutes.login), child: const Text('Use Password Instead')),
          ],
        ),
      ),
    );
  }
}
