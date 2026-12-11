import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_router.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/services/financial_calculator.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class CurrencySettingsScreen extends ConsumerStatefulWidget {
  const CurrencySettingsScreen({super.key});

  @override
  ConsumerState<CurrencySettingsScreen> createState() => _CurrencySettingsScreenState();
}

class _CurrencySettingsScreenState extends ConsumerState<CurrencySettingsScreen> {
  static const List<String> _supported = [
    'USD', 'EUR', 'GBP', 'PKR', 'JPY', 'AED', 'SAR', 'CAD', 'AUD', 'CHF', 'CNY', 'INR',
  ];

  late String _base;
  late bool _showOriginal;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(appStateProvider).settings;
    _base = s.baseCurrency;
    _showOriginal = s.showOriginalCurrency;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final current = ref.read(appStateProvider).settings;
      await ref.read(appStateProvider.notifier).updateSettings(
            current.copyWith(baseCurrency: _base, showOriginalCurrency: _showOriginal),
          );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Currency settings saved.'), backgroundColor: AppColors.success),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save currency settings: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final settings = state.settings;
    final currencies = {..._supported, ...state.currencies, settings.baseCurrency, _base}.toList()..sort();
    final missingRates = FinancialCalculator.missingRateCount(state);

    return Scaffold(
      appBar: AppBar(title: const Text('Currency Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: currencies.contains(_base) ? _base : settings.baseCurrency,
                  decoration: const InputDecoration(labelText: 'Base currency', prefixIcon: Icon(Icons.attach_money_rounded)),
                  items: currencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: _saving ? null : (v) => setState(() => _base = v ?? _base),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  value: _showOriginal,
                  onChanged: _saving ? null : (v) => setState(() => _showOriginal = v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show original transaction currency'),
                  subtitle: const Text('Display the original currency alongside converted values where supported.'),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warningSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.warning),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Changing the base currency does not rewrite historical records. Existing transactions keep their captured currency/base amounts. Records in other currencies need an exchange rate to $_base for accurate conversion.',
                          style: const TextStyle(color: AppColors.secondaryText, fontSize: 11.5, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _InfoRow(label: 'Current saved base', value: settings.baseCurrency),
                const SizedBox(height: 8),
                _InfoRow(
                  label: 'Records missing conversion rate',
                  value: '$missingRates',
                  valueColor: missingRates > 0 ? AppColors.warning : AppColors.success,
                ),
                const SizedBox(height: 8),
                _InfoRow(label: 'Configured exchange rates', value: '${state.exchangeRates.length}'),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('${AppRoutes.more}/exchange-rates'),
                        icon: const Icon(Icons.currency_exchange_rounded, size: 16),
                        label: const Text('Manage exchange rates'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                MuallimGoldButton(
                  label: _saving ? 'Saving...' : 'Save currency settings',
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.valueColor});
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: AppColors.mutedText, fontSize: 12.5))),
        Text(value, style: TextStyle(color: valueColor ?? AppColors.primaryText, fontWeight: FontWeight.w700, fontSize: 12.5)),
      ],
    );
  }
}
