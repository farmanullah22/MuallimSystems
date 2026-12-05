import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_router.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _business = TextEditingController(text: 'Muallim Group');
  final _owner = TextEditingController(text: 'Muallim Owner');
  String _currency = 'USD';
  bool _loading = false;

  @override
  void dispose() { _business.dispose(); _owner.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Initial Setup')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Form(
          key: _formKey,
          child: Column(children: [
            TextFormField(controller: _business, decoration: const InputDecoration(labelText: 'Business Name'), validator: (v) => v == null || v.isEmpty ? 'Required' : null),
            const SizedBox(height: 16),
            TextFormField(controller: _owner, decoration: const InputDecoration(labelText: 'Owner Name'), validator: (v) => v == null || v.isEmpty ? 'Required' : null),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _currency,
              decoration: const InputDecoration(labelText: 'Base Currency'),
              items: const ['USD', 'EUR', 'PKR', 'JPY'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _currency = v ?? 'USD'),
            ),
            const SizedBox(height: 24),
            MuallimGoldButton(label: 'Complete Setup', onPressed: _save, isLoading: _loading),
          ]),
        ),
      ),
    );
  }
}
