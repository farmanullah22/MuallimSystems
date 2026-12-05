import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_gold_button.dart';
import '../../../shared/widgets/muallim_states.dart';

class TransactionDetailsScreen extends ConsumerWidget {
  const TransactionDetailsScreen({super.key, required this.transactionId});
  final String transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tx = ref.watch(appStateProvider).personalTransactions.where((e) => e.id == transactionId).firstOrNull;
    if (tx == null) return Scaffold(appBar: AppBar(), body: const MuallimEmptyState(icon: Icons.search_off, title: 'Not found', message: 'This transaction could not be found.'));
    return Scaffold(
      appBar: AppBar(title: const Text('Transaction Details')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(children: [
              Icon(tx.type == TransactionType.income ? Icons.south_west : Icons.north_east, color: tx.type == TransactionType.income ? AppColors.success : AppColors.error, size: 34),
              const SizedBox(height: 12),
              Text('${tx.type == TransactionType.income ? '+' : '-'}${AppFormatters.currency(tx.amount, currency: tx.currency)}', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: tx.type == TransactionType.income ? AppColors.success : AppColors.error)),
              const SizedBox(height: 4),
              Text(tx.title, style: const TextStyle(color: AppColors.secondaryText)),
            ]),
          ),
          const SizedBox(height: 16),
          MuallimCard(child: Column(children: [
            _row('Type', tx.type == TransactionType.income ? 'Income' : 'Expense'),
            _row('Category', tx.category),
            _row('Date', AppFormatters.date(tx.date)),
            _row('Payment Method', tx.paymentMethod),
            _row('Currency', tx.currency),
            _row('Description', tx.description.isEmpty ? '—' : tx.description),
            _row('Receipt', tx.attachment ?? 'No attachment'),
          ])),
          const SizedBox(height: 20),
          MuallimGoldButton(label: 'Edit', onPressed: () => context.push('/personal/add?type=${tx.type == TransactionType.income ? 'income' : 'expense'}&id=${tx.id}')),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Receipt download prepared (mock).'))); }, child: const Text('Download Receipt')),
          const SizedBox(height: 12),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.error, side: const BorderSide(color: AppColors.error)),
            onPressed: () async {
              final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(title: const Text('Delete Transaction'), content: const Text('This action cannot be undone.'), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: AppColors.error)))]));
              if (ok == true) {
                ref.read(appStateProvider.notifier).deletePersonalTransaction(tx.id);
                if (context.mounted) context.pop();
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [Expanded(child: Text(label, style: const TextStyle(color: AppColors.mutedText))), Expanded(child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w500)))]),
    );
  }
}
