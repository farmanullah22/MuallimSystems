import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../data/mock/app_state.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class BusinessInfoScreen extends ConsumerStatefulWidget {
  const BusinessInfoScreen({super.key});

  @override
  ConsumerState<BusinessInfoScreen> createState() => _BusinessInfoScreenState();
}

class _BusinessInfoScreenState extends ConsumerState<BusinessInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _tagline;
  late final TextEditingController _type;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _country;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(appStateProvider).settings;
    _name = TextEditingController(text: s.businessName);
    _tagline = TextEditingController(text: s.tagline);
    _type = TextEditingController(text: s.businessType);
    _address = TextEditingController(text: s.address);
    _city = TextEditingController(text: s.city);
    _country = TextEditingController(text: s.country);
  }

  @override
  void dispose() {
    _name.dispose();
    _tagline.dispose();
    _type.dispose();
    _address.dispose();
    _city.dispose();
    _country.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final current = ref.read(appStateProvider).settings;
      await ref.read(appStateProvider.notifier).updateSettings(
            current.copyWith(
              businessName: _name.text.trim(),
              tagline: _tagline.text.trim(),
              businessType: _type.text.trim(),
              address: _address.text.trim(),
              city: _city.text.trim(),
              country: _country.text.trim(),
            ),
          );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Business information saved.'), backgroundColor: AppColors.success),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save business information: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appStateProvider).settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Business Information')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Business name', prefixIcon: Icon(Icons.business_outlined)),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Business name is required.' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _tagline,
                    decoration: const InputDecoration(labelText: 'Tagline', prefixIcon: Icon(Icons.short_text_rounded)),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _type,
                    decoration: const InputDecoration(labelText: 'Business type', prefixIcon: Icon(Icons.category_outlined)),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Business type is required.' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _address,
                    decoration: const InputDecoration(labelText: 'Address', prefixIcon: Icon(Icons.location_on_outlined)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _city,
                          decoration: const InputDecoration(labelText: 'City'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _country,
                          decoration: const InputDecoration(labelText: 'Country'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'Base currency (read-only)', prefixIcon: Icon(Icons.attach_money_rounded)),
                    child: Text(
                      settings.baseCurrency,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Change base currency from Currency Settings. Historical records keep their original/base amounts.',
                    style: TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                  ),
                  const SizedBox(height: 18),
                  MuallimGoldButton(
                    label: _saving ? 'Saving...' : 'Save business information',
                    onPressed: _saving ? null : _save,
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
