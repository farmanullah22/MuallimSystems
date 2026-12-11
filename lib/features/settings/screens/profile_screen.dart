import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../data/auth/auth_notifier.dart';
import '../../../data/mock/app_state.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(appStateProvider).settings;
    _name = TextEditingController(text: settings.ownerName);
    _email = TextEditingController(text: settings.ownerEmail);
    _phone = TextEditingController(text: settings.ownerPhone);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'MG';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final name = _name.text.trim();
    final email = _email.text.trim();
    final phone = _phone.text.trim();
    try {
      final settings = ref.read(appStateProvider).settings;
      final nameOrEmailChanged = name != settings.ownerName || email != settings.ownerEmail;

      if (nameOrEmailChanged) {
        final ok = await ref.read(authStateProvider.notifier).updateProfile(name: name, email: email);
        if (!ok) {
          final err = ref.read(authStateProvider).error ?? 'Could not update profile.';
          messenger.showSnackBar(SnackBar(content: Text(err), backgroundColor: AppColors.error));
          return;
        }
      }

      // Persist phone (and keep name/email in sync) in workspace settings.
      final latest = ref.read(appStateProvider).settings;
      await ref.read(appStateProvider.notifier).updateSettings(
            latest.copyWith(ownerName: name, ownerEmail: email, ownerPhone: phone),
          );

      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Profile saved.'), backgroundColor: AppColors.success),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save profile: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appStateProvider).settings;
    final auth = ref.watch(authStateProvider);
    final displayName = _name.text.trim().isEmpty ? settings.ownerName : _name.text.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Owner Profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: AppColors.primaryGold.withValues(alpha: 0.15),
              child: Text(
                _initials(displayName.isEmpty ? 'Owner' : displayName),
                style: const TextStyle(color: AppColors.primaryGold, fontSize: 28, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              settings.ownerEmail.isEmpty ? 'No email set' : settings.ownerEmail,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 12.5),
            ),
          ),
          const SizedBox(height: 24),
          MuallimCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Name is required.';
                      if (v.trim().length < 2) return 'Enter a full name.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.email_outlined)),
                    validator: (v) {
                      final value = (v ?? '').trim();
                      if (value.isEmpty) return 'Email is required.';
                      final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
                      if (!ok) return 'Enter a valid email address.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone (optional)', prefixIcon: Icon(Icons.phone_outlined)),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.infoSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, size: 16, color: AppColors.info),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Your name and email are used for the workspace profile. Changing the email also updates the local sign-in account email on this device. Phone is stored in workspace settings only.',
                            style: TextStyle(color: AppColors.secondaryText, fontSize: 11.5, height: 1.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  MuallimGoldButton(
                    label: _saving ? 'Saving...' : 'Save profile',
                    onPressed: _saving || auth.busy ? null : _save,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
