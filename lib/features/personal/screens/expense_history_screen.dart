import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_states.dart';

class ExpenseHistoryScreen extends ConsumerStatefulWidget {
  const ExpenseHistoryScreen({super.key});
  @override
  ConsumerState<ExpenseHistoryScreen> createState() => _ExpenseHistoryScreenState();
}

class _ExpenseHistoryScreenState extends ConsumerState<ExpenseHistoryScreen> {
  String _query = '';
  String _type = 'All';
  String _category = 'All';

  @override
  Widget build(BuildContext context) {
    final txs = ref.watch(appStateProvider).personalTransactions.where((t) {
      final q = _query.toLowerCase();
      final matchesQuery = t.title.toLowerCase().contains(q) || t.category.toLowerCase().contains(q);
      final matchesType = _type == 'All' || (_type == 'Income' && t.type == TransactionType.income) || (_type == 'Expense' && t.type == TransactionType.expense);
      final matchesCategory = _category == 'All' || t.category == _category;
      return matchesQuery && matchesType && matchesCategory;
    }).toList()..sort((a, b) => b.date.compareTo(a.date));

    final categories = ['All', ...{...ref.watch(appStateProvider).personalTransactions.map((e) => e.category)}];

    return Scaffold(
      appBar: AppBar(title: const Text('Expense History'), actions: [IconButton(onPressed: () => context.push('${AppRoutes.personal}/add'), icon: const Icon(Icons.add))]),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(children: [
              TextField(decoration: const InputDecoration(hintText: 'Search transactions', prefixIcon: Icon(Icons.search)), onChanged: (v) => setState(() => _query = v)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: DropdownButtonFormField<String>(initialValue: _type, decoration: const InputDecoration(labelText: 'Type'), items: const ['All', 'Income', 'Expense'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => _type = v ?? 'All'))),
                const SizedBox(width: 12),
                Expanded(child: DropdownButtonFormField<String>(initialValue: categories.contains(_category) ? _category : 'All', decoration: const InputDecoration(labelText: 'Category'), items: categories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => _category = v ?? 'All'))),
              ]),
            ]),
          ),
          Expanded(
            child: txs.isEmpty
                ? const MuallimEmptyState(icon: Icons.receipt_long_outlined, title: 'No transactions found', message: 'Try adjusting your filters or add a new transaction.')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, 0, AppSpacing.screenPadding, 24),
                    itemCount: txs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final t = txs[i];
                      return MuallimCard(
                        onTap: () => context.push('${AppRoutes.personal}/transaction/${t.id}'),
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text('${t.category} • ${t.paymentMethod}', style: const TextStyle(color: AppColors.mutedText, fontSize: 12)),
                            Text(AppFormatters.date(t.date), style: const TextStyle(color: AppColors.mutedText, fontSize: 12)),
                          ])),
                          Text('${t.type == TransactionType.income ? '+' : '-'}${AppFormatters.currency(t.amount, currency: t.currency)}', style: TextStyle(fontWeight: FontWeight.w700, color: t.type == TransactionType.income ? AppColors.success : AppColors.error)),
                        ]),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

