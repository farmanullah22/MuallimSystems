import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/auth/auth_notifier.dart';
import '../../../data/mock/app_state.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class SecuritySettingsScreen extends ConsumerStatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  ConsumerState<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends ConsumerState<SecuritySettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNext = true;
  bool _obscureConfirm = true;
  bool _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ok = await ref.read(authStateProvider.notifier).changePassword(
            currentPassword: _current.text,
            newPassword: _next.text,
          );
      final auth = ref.read(authStateProvider);
      if (!ok) {
        messenger.showSnackBar(
          SnackBar(content: Text(auth.error ?? 'Password could not be changed.'), backgroundColor: AppColors.error),
        );
        return;
      }
      _current.clear();
      _next.clear();
      _confirm.clear();
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Password updated.'), backgroundColor: AppColors.success),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Password could not be changed: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Sign out of Muallim Group on this device? Your local data stays on this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sign out', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(authStateProvider.notifier).signOut();
    if (mounted) context.go(AppRoutes.login);
  }

  Future<void> _regenerateRecoveryCode() async {
    final passwordController = TextEditingController();
    bool submitting = false;
    String? localError;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> submit() async {
              final password = passwordController.text;
              if (password.isEmpty) {
                setDialogState(() => localError = 'Enter your current password.');
                return;
              }
              setDialogState(() {
                submitting = true;
                localError = null;
              });
              final code = await ref.read(authStateProvider.notifier).regenerateRecoveryCode(password: password);
              final err = ref.read(authStateProvider).error;
              if (code == null) {
                setDialogState(() {
                  submitting = false;
                  localError = err ?? 'Recovery code could not be regenerated.';
                });
                return;
              }
              if (dialogContext.mounted) Navigator.pop(dialogContext, code);
            }

            return AlertDialog(
              title: const Text('Regenerate recovery code'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'This creates a new recovery code for the local owner account. The old recovery code will stop working. Store the new code safely offline.',
                    style: TextStyle(fontSize: 13, height: 1.45),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Current password'),
                    onSubmitted: (_) => submitting ? null : submit(),
                  ),
                  if (localError != null) ...[
                    const SizedBox(height: 10),
                    Text(localError!, style: const TextStyle(color: AppColors.error, fontSize: 12)),
                  ],
                ],
              ),
              actions: [
                TextButton(onPressed: submitting ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
                FilledButton(onPressed: submitting ? null : submit, child: Text(submitting ? 'Working...' : 'Regenerate')),
              ],
            );
          },
        );
      },
    );
    passwordController.dispose();

    if (result == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New recovery code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Save this recovery code now. It is shown only once and is needed if you forget your password.',
              style: TextStyle(fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.softGoldBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.25)),
              ),
              child: SelectableText(
                result,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: 1.2),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: result));
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Recovery code copied.'), backgroundColor: AppColors.success),
              );
            },
            child: const Text('Copy'),
          ),
          FilledButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('I saved it')),
        ],
      ),
    );
    ref.read(authStateProvider.notifier).clearRecoveryCode();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final expires = auth.expiresAt;
    final sessionText = expires == null
        ? 'No active session expiry is available.'
        : 'Session expires ${AppFormatters.date(expires)} ${AppFormatters.time(expires)} (local device session).';

    return Scaffold(
      appBar: AppBar(title: const Text('Security Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Change password', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text(
                    'This verifies your current local password before saving a new one.',
                    style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _current,
                    obscureText: _obscureCurrent,
                    decoration: InputDecoration(
                      labelText: 'Current password',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
                        icon: Icon(_obscureCurrent ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      ),
                    ),
                    validator: (v) => (v == null || v.isEmpty) ? 'Enter your current password.' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _next,
                    obscureText: _obscureNext,
                    decoration: InputDecoration(
                      labelText: 'New password',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscureNext = !_obscureNext),
                        icon: Icon(_obscureNext ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      ),
                    ),
                    validator: (v) {
                      final value = v ?? '';
                      if (value.isEmpty) return 'Enter a new password.';
                      if (value.length < 8) return 'Use at least 8 characters.';
                      if (!RegExp(r'[A-Za-z]').hasMatch(value) || !RegExp(r'\d').hasMatch(value)) {
                        return 'Use at least one letter and one number.';
                      }
                      if (value == _current.text) return 'New password must be different.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirm,
                    obscureText: _obscureConfirm,
                    decoration: InputDecoration(
                      labelText: 'Confirm new password',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                        icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      ),
                    ),
                    validator: (v) => v != _next.text ? 'Passwords do not match.' : null,
                  ),
                  const SizedBox(height: 16),
                  MuallimGoldButton(
                    label: _saving || auth.busy ? 'Updating...' : 'Update password',
                    onPressed: _saving || auth.busy ? null : _changePassword,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Session', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                _Row(label: 'Signed in as', value: auth.ownerEmail ?? ref.watch(appStateProvider).settings.ownerEmail),
                const SizedBox(height: 8),
                _Row(label: 'Session', value: sessionText),
                const SizedBox(height: 6),
                const Text(
                  'Last password change time is not stored by the current local auth schema, so it is not shown.',
                  style: TextStyle(color: AppColors.faintText, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Recovery code', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text(
                  'A recovery code can reset the local owner password if you forget it. For security, the existing code is never displayed again; you can generate a new one after confirming your password.',
                  style: TextStyle(color: AppColors.mutedText, fontSize: 12.5, height: 1.45),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: auth.busy ? null : _regenerateRecoveryCode,
                  icon: const Icon(Icons.key_rounded, size: 16),
                  label: const Text('Regenerate recovery code'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MuallimCard(
            borderColor: AppColors.error.withValues(alpha: 0.18),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.logout_rounded, size: 18, color: AppColors.error),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sign out', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      SizedBox(height: 2),
                      Text('End this local session on the current device.', style: TextStyle(color: AppColors.mutedText, fontSize: 11.5)),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: auth.busy ? null : _logout,
                  child: const Text('Sign out', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 110, child: Text(label, style: const TextStyle(color: AppColors.mutedText, fontSize: 12.5))),
        Expanded(child: Text(value, style: const TextStyle(color: AppColors.primaryText, fontSize: 12.5, fontWeight: FontWeight.w500))),
      ],
    );
  }
}
