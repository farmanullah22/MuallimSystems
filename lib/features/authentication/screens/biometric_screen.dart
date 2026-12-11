import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_router.dart';
import '../../../data/auth/auth_notifier.dart';
import '../../../data/mock/app_state.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class BiometricScreen extends ConsumerStatefulWidget {
  const BiometricScreen({super.key});

  @override
  ConsumerState<BiometricScreen> createState() => _BiometricScreenState();
}

class _BiometricScreenState extends ConsumerState<BiometricScreen> {
  bool _loading = false;

  Future<void> _authenticate() async {
    setState(() => _loading = true);
    final success = await ref.read(authStateProvider.notifier).signInWithBiometrics();
    if (!mounted) return;
    setState(() => _loading = false);
    if (success) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final enabled = ref.watch(appStateProvider.select((s) => s.settings.biometricEnabled));
    return Scaffold(
      appBar: AppBar(title: const Text('Biometric Login')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryGold.withValues(alpha: 0.12),
                      border: Border.all(
                        color: AppColors.primaryGold.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(Icons.fingerprint, size: 56, color: AppColors.primaryGold),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Authenticate to Continue',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    enabled
                        ? 'Use your device biometric or screen lock to unlock this workspace.'
                        : 'Biometric login has not been enabled. Sign in with your '
                            'password, then enable it in Settings ? Security.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.secondaryText, height: 1.5),
                  ),
                  if (auth.error != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      auth.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.error, fontSize: 12.5),
                    ),
                  ],
                  const SizedBox(height: 28),
                  MuallimGoldButton(
                    label: 'Authenticate',
                    icon: Icons.fingerprint,
                    onPressed: (!enabled || _loading || auth.busy) ? null : _authenticate,
                    isLoading: _loading || auth.busy,
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => context.go(AppRoutes.login),
                    child: const Text('Use Password Instead'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
