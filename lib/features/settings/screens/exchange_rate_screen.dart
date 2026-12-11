import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/muallim_card.dart';

class ExchangeRateScreen extends ConsumerWidget {
  const ExchangeRateScreen({super.key});

  static const List<String> _currencies = [
    'USD', 'EUR', 'GBP', 'PKR', 'JPY', 'AED', 'SAR', 'CAD', 'AUD', 'CHF', 'CNY', 'INR',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final rates = [...state.exchangeRates]..sort((a, b) {
        final byDate = b.effectiveDate.compareTo(a.effectiveDate);
        if (byDate != 0) return byDate;
        return '${a.fromCurrency}-${a.toCurrency}'.compareTo('${b.fromCurrency}-${b.toCurrency}');
      });
    final currencyOptions = {..._currencies, ...state.currencies, state.settings.baseCurrency}.toList()..sort();

    return Scaffold(
      appBar: AppBar(title: const Text('Exchange Rates')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDialog(context, ref, currencyOptions, state.settings.baseCurrency),
        icon: const Icon(Icons.add),
        label: const Text('Add rate'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          const Text(
            'Exchange rates are stored locally and entered manually. They are used to convert non-base records for reporting. Historical records keep their original captured amounts; changing rates affects conversions, not stored source values.',
            style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.45),
          ),
          const SizedBox(height: 8),
          Text(
            'Base currency: ${state.settings.baseCurrency}',
            style: const TextStyle(color: AppColors.mutedText, fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          if (rates.isEmpty)
            MuallimCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Column(
                  children: [
                    Icon(Icons.currency_exchange_rounded, size: 34, color: AppColors.primaryGold.withValues(alpha: 0.8)),
                    const SizedBox(height: 10),
                    const Text('No exchange rates yet', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    const Text(
                      'Add a rate when you use a currency different from your base currency.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.mutedText, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            )
          else
            ...rates.map((rate) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: MuallimCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.softGoldBackground,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.18)),
                          ),
                          child: const Icon(Icons.swap_horiz_rounded, color: AppColors.deepGold, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${rate.fromCurrency} → ${rate.toCurrency}',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Effective ${AppFormatters.date(rate.effectiveDate)}${rate.note.trim().isEmpty ? '' : ' • ${rate.note.trim()}'}',
                                style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              rate.rate.toStringAsFixed(rate.rate >= 1 ? 4 : 6),
                              style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            Text(
                              '1 ${rate.fromCurrency}',
                              style: const TextStyle(color: AppColors.faintText, fontSize: 10.5),
                            ),
                          ],
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Delete rate',
                          onPressed: () => _confirmDelete(context, ref, rate),
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                        ),
                      ],
                    ),
                  ),
                )),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Future<void> _showAddDialog(
    BuildContext context,
    WidgetRef ref,
    List<String> currencies,
    String baseCurrency,
  ) async {
    final formKey = GlobalKey<FormState>();
    String from = baseCurrency;
    String to = currencies.firstWhere((c) => c != baseCurrency, orElse: () => 'EUR');
    final rateController = TextEditingController();
    final noteController = TextEditingController();
    DateTime effectiveDate = DateTime.now();
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> pickDate() async {
              final picked = await showDatePicker(
                context: dialogContext,
                initialDate: effectiveDate,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) setDialogState(() => effectiveDate = picked);
            }

            Future<void> submit() async {
              if (!formKey.currentState!.validate()) return;
              if (from == to) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Choose two different currencies.'), backgroundColor: AppColors.error),
                );
                return;
              }
              setDialogState(() => saving = true);
              try {
                final rate = double.parse(rateController.text.trim());
                await ref.read(appStateProvider.notifier).addExchangeRate(
                      ExchangeRate(
                        id: const Uuid().v4(),
                        fromCurrency: from,
                        toCurrency: to,
                        rate: rate,
                        effectiveDate: effectiveDate,
                        note: noteController.text.trim(),
                      ),
                    );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Exchange rate saved.'), backgroundColor: AppColors.success),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$e'), backgroundColor: AppColors.error),
                  );
                }
              } finally {
                if (dialogContext.mounted) setDialogState(() => saving = false);
              }
            }

            return AlertDialog(
              title: const Text('Add exchange rate'),
              content: SizedBox(
                width: 420,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: from,
                          decoration: const InputDecoration(labelText: 'From currency'),
                          items: currencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: saving ? null : (v) => setDialogState(() => from = v ?? from),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: to,
                          decoration: const InputDecoration(labelText: 'To currency'),
                          items: currencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: saving ? null : (v) => setDialogState(() => to = v ?? to),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: rateController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(labelText: 'Rate (1 $from = ? $to)'),
                          validator: (v) {
                            final raw = (v ?? '').trim();
                            final parsed = double.tryParse(raw);
                            if (parsed == null) return 'Enter a valid number.';
                            if (parsed <= 0) return 'Rate must be greater than zero.';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: saving ? null : pickDate,
                          borderRadius: BorderRadius.circular(8),
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: 'Effective date', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                            child: Text(AppFormatters.date(effectiveDate)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: noteController,
                          decoration: const InputDecoration(labelText: 'Note (optional)'),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
                FilledButton(onPressed: saving ? null : submit, child: Text(saving ? 'Saving...' : 'Save rate')),
              ],
            );
          },
        );
      },
    );

    rateController.dispose();
    noteController.dispose();
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, ExchangeRate rate) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete exchange rate'),
        content: Text(
          'Delete ${rate.fromCurrency} → ${rate.toCurrency} (${rate.rate}) effective ${AppFormatters.date(rate.effectiveDate)}? This removes the manual rate from local data.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(appStateProvider.notifier).deleteExchangeRate(rate.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Exchange rate deleted.'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: AppColors.error),
        );
      }
    }
  }
}
