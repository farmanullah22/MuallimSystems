import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../data/services/financial_calculator.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_states.dart';
import 'personal_finance_utils.dart';

class ExpenseHistoryScreen extends ConsumerStatefulWidget {
  const ExpenseHistoryScreen({super.key});

  @override
  ConsumerState<ExpenseHistoryScreen> createState() => _ExpenseHistoryScreenState();
}

class _ExpenseHistoryScreenState extends ConsumerState<ExpenseHistoryScreen> {
  String _query = '';
  String _typeFilter = 'All';
  String _category = 'All';
  PersonalPeriod _period = PersonalPeriod.thisMonth;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final base = state.settings.baseCurrency;
    final range = _period.range(DateTime.now());
    final query = _query.trim().toLowerCase();

    final categoryNames = <String>{
      for (final category in state.categories) category.name,
      for (final tx in state.personalTransactions) tx.category,
    }.toList()
      ..sort();

    final filtered = state.personalTransactions.where((tx) {
      if (!withinPeriod(tx.date, range)) return false;
      if (_typeFilter == 'Income' && tx.type != TransactionType.income) return false;
      if (_typeFilter == 'Expense' && tx.type != TransactionType.expense) return false;
      if (_category != 'All' && tx.category != _category) return false;
      if (query.isEmpty) return true;
      return tx.title.toLowerCase().contains(query) ||
          tx.category.toLowerCase().contains(query) ||
          tx.description.toLowerCase().contains(query);
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final income = normalizedTotal(
      state,
      filtered.where((tx) => tx.type == TransactionType.income),
    );
    final expense = normalizedTotal(
      state,
      filtered.where((tx) => tx.type == TransactionType.expense),
    );
    final net = income - expense;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
        actions: [
          IconButton(
            tooltip: 'Add transaction',
            onPressed: () => context.push('${AppRoutes.personal}/add'),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              AppSpacing.md,
            ),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by title, category or description',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: AppSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 620;
                    final typeFilter = DropdownButtonFormField<String>(
                      key: ValueKey('history-type-$_typeFilter'),
                      initialValue: _typeFilter,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items: const [
                        DropdownMenuItem(value: 'All', child: Text('All')),
                        DropdownMenuItem(value: 'Income', child: Text('Income')),
                        DropdownMenuItem(value: 'Expense', child: Text('Expense')),
                      ],
                      onChanged: (value) => setState(() => _typeFilter = value ?? 'All'),
                    );
                    final categoryFilter = DropdownButtonFormField<String>(
                      key: ValueKey('history-category-$_category'),
                      initialValue: categoryNames.contains(_category) ? _category : 'All',
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        const DropdownMenuItem(value: 'All', child: Text('All categories')),
                        ...categoryNames.map(
                          (name) => DropdownMenuItem(value: name, child: Text(name)),
                        ),
                      ],
                      onChanged: (value) => setState(() => _category = value ?? 'All'),
                    );
                    final periodFilter = DropdownButtonFormField<PersonalPeriod>(
                      key: ValueKey('history-period-${_period.name}'),
                      initialValue: _period,
                      decoration: const InputDecoration(labelText: 'Period'),
                      items: PersonalPeriod.values
                          .map(
                            (period) => DropdownMenuItem(
                              value: period,
                              child: Text(period.label),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(
                        () => _period = value ?? PersonalPeriod.thisMonth,
                      ),
                    );

                    if (!wide) {
                      return Column(
                        children: [
                          typeFilter,
                          const SizedBox(height: AppSpacing.md),
                          categoryFilter,
                          const SizedBox(height: AppSpacing.md),
                          periodFilter,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: typeFilter),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: categoryFilter),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: periodFilter),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                _SummaryStrip(income: income, expense: expense, net: net, currency: base),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? MuallimEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions found',
                    message: state.personalTransactions.isEmpty
                        ? 'Add your first personal transaction to start building history.'
                        : 'No records match this search, filter or period.',
                    actionLabel: state.personalTransactions.isEmpty ? 'Add transaction' : null,
                    onAction: state.personalTransactions.isEmpty
                        ? () => context.push('${AppRoutes.personal}/add')
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      0,
                      AppSpacing.screenPadding,
                      AppSpacing.xxl,
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final tx = filtered[index];
                      final isIncome = tx.type == TransactionType.income;
                      final accent = isIncome ? AppColors.success : AppColors.error;
                      final baseValue = FinancialCalculator.transaction(state, tx);
                      final showOriginal =
                          state.settings.showOriginalCurrency && tx.currency != base;
                      return MuallimCard(
                        onTap: () => context.push(
                          '${AppRoutes.personal}/transaction/${tx.id}',
                        ),
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                isIncome
                                    ? Icons.south_west_rounded
                                    : Icons.north_east_rounded,
                                color: accent,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${tx.category} · ${tx.paymentMethod}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.mutedText,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    AppFormatters.date(tx.date),
                                    style: const TextStyle(
                                      color: AppColors.mutedText,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  if (showOriginal) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      'Original: ${AppFormatters.currency(tx.amount, currency: tx.currency)}',
                                      style: const TextStyle(
                                        color: AppColors.faintText,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${isIncome ? '+' : '−'}${AppFormatters.currency(baseValue, currency: base)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: accent,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  isIncome ? 'Income' : 'Expense',
                                  style: const TextStyle(
                                    color: AppColors.mutedText,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({
    required this.income,
    required this.expense,
    required this.net,
    required this.currency,
  });

  final double income;
  final double expense;
  final double net;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return MuallimCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: _metric('Income', income, AppColors.success, currency),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _metric('Expenses', expense, AppColors.error, currency),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _metric('Net', net, net >= 0 ? AppColors.primaryGold : AppColors.error, currency),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, double value, Color color, String currency) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.mutedText, fontSize: 10.5),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            AppFormatters.currency(value, currency: currency),
            style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
        ),
      ],
    );
  }
}
