import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../data/auth/auth_notifier.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/services/biometric_service.dart';
import '../../../shared/widgets/muallim_card.dart';

class BiometricSettingsScreen extends ConsumerStatefulWidget {
  const BiometricSettingsScreen({super.key});

  @override
  ConsumerState<BiometricSettingsScreen> createState() => _BiometricSettingsScreenState();
}

class _BiometricSettingsScreenState extends ConsumerState<BiometricSettingsScreen> {
  bool _working = false;

  String _availabilityLabel(BiometricAvailability availability) {
    switch (availability) {
      case BiometricAvailability.available:
        return 'Biometric hardware is available on this device.';
      case BiometricAvailability.noHardware:
        return 'This device does not report biometric hardware.';
      case BiometricAvailability.notEnrolled:
        return 'No fingerprint/face is enrolled on this device. Enroll it in the operating system first.';
      case BiometricAvailability.unsupported:
        return 'Biometric authentication is not supported on this platform/device.';
      case BiometricAvailability.error:
        return 'Biometric availability could not be determined right now.';
    }
  }

  Color _availabilityColor(BiometricAvailability availability) {
    switch (availability) {
      case BiometricAvailability.available:
        return AppColors.success;
      case BiometricAvailability.notEnrolled:
        return AppColors.warning;
      case BiometricAvailability.noHardware:
      case BiometricAvailability.unsupported:
      case BiometricAvailability.error:
        return AppColors.error;
    }
  }

  Future<void> _toggle(bool value) async {
    setState(() => _working = true);
    final messenger = ScaffoldMessenger.of(context);
    final authNotifier = ref.read(authStateProvider.notifier);
    try {
      final availability = await authNotifier.biometricAvailability();
      if (value && availability != BiometricAvailability.available) {
        messenger.showSnackBar(
          SnackBar(content: Text(_availabilityLabel(availability)), backgroundColor: AppColors.error),
        );
        return;
      }

      // When enabling, require a real biometric prompt so we don't persist a false-positive toggle.
      if (value) {
        final biometric = ref.read(biometricServiceProvider);
        final verified = await biometric.authenticate(reason: 'Confirm biometric to enable biometric sign-in');
        if (!verified) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Biometric confirmation was not completed. Setting was not enabled.'),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }
      }

      final ok = await authNotifier.setBiometricEnabled(value);
      final auth = ref.read(authStateProvider);
      if (!ok) {
        messenger.showSnackBar(
          SnackBar(content: Text(auth.error ?? 'Biometric setting could not be saved.'), backgroundColor: AppColors.error),
        );
        return;
      }

      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(value ? 'Biometric sign-in enabled.' : 'Biometric sign-in disabled.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not update biometric setting: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appStateProvider).settings;
    final auth = ref.watch(authStateProvider);
    final availabilityFuture = ref.watch(biometricServiceProvider).availability();

    return Scaffold(
      appBar: AppBar(title: const Text('Biometric Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  value: settings.biometricEnabled,
                  onChanged: _working || auth.busy ? null : _toggle,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enable biometric sign-in'),
                  subtitle: const Text('Use device biometrics (fingerprint/face) for local sign-in when supported.'),
                ),
                const SizedBox(height: 8),
                FutureBuilder<BiometricAvailability>(
                  future: availabilityFuture,
                  builder: (context, snapshot) {
                    final availability = snapshot.data;
                    final text = availability == null
                        ? 'Checking device biometric availability...'
                        : _availabilityLabel(availability);
                    final color = availability == null ? AppColors.mutedText : _availabilityColor(availability);
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: color.withValues(alpha: 0.22)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.fingerprint_rounded, size: 18, color: color),
                          const SizedBox(width: 8),
                          Expanded(child: Text(text, style: TextStyle(color: color, fontSize: 12.5, height: 1.45))),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'This setting is stored locally. It does not create an online account or cloud sync. If biometrics are unavailable, use your password.',
                  style: TextStyle(color: AppColors.mutedText, fontSize: 11.5, height: 1.45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
