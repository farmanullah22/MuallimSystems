import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/validators.dart';
import '../../../data/auth/auth_notifier.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _business = TextEditingController(text: 'Muallim Group');
  final _owner = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _currency = 'USD';
  bool _obscure = true;
  bool _saving = false;

  @override
  void dispose() {
    _business.dispose();
    _owner.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final result = await ref.read(authStateProvider.notifier).completeSetup(
          businessName: _business.text,
          ownerName: _owner.text,
          email: _email.text,
          password: _password.text,
          baseCurrency: _currency,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result == null) return;
    await _showRecoveryCode(result.recoveryCode);
    if (!mounted) return;
    ref.read(authStateProvider.notifier).clearRecoveryCode();
    context.go(AppRoutes.home);
  }

  Future<void> _showRecoveryCode(String code) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.key_rounded, color: AppColors.primaryGold),
            SizedBox(width: 10),
            Expanded(child: Text('Save your recovery code')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This one-time code is the only way to reset your password if you '
              'forget it. It will not be shown again.',
              style: TextStyle(color: AppColors.secondaryText, height: 1.5),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: AppColors.softGoldBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.35)),
              ),
              child: SelectableText(
                code,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.2,
                  color: AppColors.deepGold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: code));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Recovery code copied.')),
                  );
                }
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy code'),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('I have saved it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    if (!auth.needsSetup) {
      return Scaffold(
        backgroundColor: AppColors.primaryBackground,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.verified_user_rounded,
                    size: 56, color: AppColors.primaryGold),
                const SizedBox(height: 18),
                const Text(
                  'This device is already set up',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign in with the owner account instead.',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
                const SizedBox(height: 22),
                MuallimGoldButton(
                  label: 'Go to Sign In',
                  onPressed: () => context.go(AppRoutes.login),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: AppColors.borderSoft),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.softGoldBackground,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.primaryGold.withValues(alpha: 0.3),
                              ),
                            ),
                            child: const Icon(Icons.business_center_rounded,
                                color: AppColors.primaryGold),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Set up your workspace',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Owner account, business profile and base currency.',
                                  style: TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      TextFormField(
                        controller: _business,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Business name',
                          prefixIcon: Icon(Icons.storefront_outlined),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Business name is required' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _owner,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Owner full name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Owner name is required' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Owner email (login)',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: AppValidators.email,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText: 'At least 8 characters, including a letter and a number.',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Password is required';
                          if (v.length < 8) return 'Use at least 8 characters';
                          if (!RegExp(r'[A-Za-z]').hasMatch(v)) return 'Include a letter';
                          if (!RegExp(r'[0-9]').hasMatch(v)) return 'Include a number';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _confirm,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _save(),
                        decoration: const InputDecoration(
                          labelText: 'Confirm password',
                          prefixIcon: Icon(Icons.lock_reset_outlined),
                        ),
                        validator: (v) =>
                            v == _password.text ? null : 'Passwords do not match',
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _currency,
                        decoration: const InputDecoration(
                          labelText: 'Base currency',
                          prefixIcon: Icon(Icons.currency_exchange_rounded),
                        ),
                        items: const ['USD', 'EUR', 'PKR', 'JPY']
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) => setState(() => _currency = v ?? 'USD'),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'All dashboards and reports are normalized to this currency. '
                        'Add exchange rates later for any other currency you use.',
                        style: TextStyle(color: AppColors.mutedText, fontSize: 11.5, height: 1.4),
                      ),
                      if (auth.error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            auth.error!,
                            style: const TextStyle(color: AppColors.error, fontSize: 12.5),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      MuallimGoldButton(
                        label: 'Create workspace',
                        onPressed: (_saving || auth.busy) ? null : _save,
                        isLoading: _saving || auth.busy,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Your password is stored only as a secure hash. '
                        'Business data stays on this device and is included in backups.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.mutedText, fontSize: 11, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
