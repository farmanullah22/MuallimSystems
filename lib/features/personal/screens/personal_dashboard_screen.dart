import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_shadows.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';
import '../../../shared/widgets/premium_action_tile.dart';
import '../../../shared/widgets/premium_hero_card.dart';
import '../../../shared/widgets/premium_page_header.dart';
import '../../../shared/widgets/premium_stat_card.dart';
import '../widgets/statement_upload_section.dart';

class PersonalDashboardScreen extends ConsumerWidget {
  const PersonalDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appState = ref.watch(appStateProvider);
    final txs = appState.personalTransactions;
    final statements = appState.personalStatements;
    final income = txs.where((t) => t.type == TransactionType.income).fold(0.0, (s, t) => s + t.amount);
    final expense = txs.where((t) => t.type == TransactionType.expense).fold(0.0, (s, t) => s + t.amount);
    final statementTax = statements.fold(0.0, (s, st) => s + st.totalTax);
    final importedDocIds = statements
        .where((st) => st.importedToLedger)
        .map((st) => st.documentId)
        .toSet();
    final manualTax = txs
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              !importedDocIds.contains(t.attachmentDocumentId) &&
              (t.category.toLowerCase().contains('tax') ||
                  t.title.toLowerCase().contains('tax')),
        )
        .fold(0.0, (s, t) => s + t.amount);
    final totalTax = statementTax + manualTax;
    final balance = income - expense;
    final savingsRate = income == 0 ? 0.0 : ((income - expense) / income).clamp(0.0, 1.0);
    final recent = [...txs]..sort((a, b) => b.date.compareTo(a.date));

    final currenciesUsed = <String>{
      for (final s in statements) s.currency,
      for (final t in txs) t.currency,
    };
    final displayCurrency = currenciesUsed.length == 1
        ? currenciesUsed.first
        : appState.settings.baseCurrency;

    final categoryTotals = <String, double>{};
    for (final t in txs.where((t) => t.type == TransactionType.expense)) {
      categoryTotals[t.category] = (categoryTotals[t.category] ?? 0) + t.amount;
    }
    final sorted = categoryTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      decoration: const BoxDecoration(gradient: AppColors.backgroundSheen),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1020;
            final gutter = constraints.maxWidth >= 760 ? 28.0 : 20.0;

            return ListView(
              padding: EdgeInsets.fromLTRB(gutter, 24, gutter, 32),
              children: [
                PremiumPageHeader(
                  eyebrow: 'Personal finance',
                  title: 'Your wealth, in one view',
                  subtitle: 'Every personal account, category and transaction — clearly organised',
                  onProfileTap: () => context.push('${AppRoutes.more}/profile'),
                  onNotificationsTap: () => context.push('/notifications'),
                  actions: [
                    _GoldPill(
                      label: 'Add transaction',
                      icon: Icons.add_rounded,
                      onTap: () => context.push('${AppRoutes.personal}/add?type=expense'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                PremiumHeroCard(
                  label: 'Available balance',
                  value: AppFormatters.currency(balance, currency: displayCurrency),
                  badge: 'Live',
                  caption: 'Across all personal accounts ($displayCurrency)',
                  icon: Icons.account_balance_wallet_rounded,
                  footer: [
                    PremiumHeroMetric(
                      label: 'Income',
                      value: AppFormatters.compactCurrency(income, currency: displayCurrency),
                      accent: const Color(0xFF7FD6B2),
                      icon: Icons.south_west_rounded,
                    ),
                    PremiumHeroMetric(
                      label: 'Expenses',
                      value: AppFormatters.compactCurrency(expense, currency: displayCurrency),
                      accent: const Color(0xFFF0A3A3),
                      icon: Icons.north_east_rounded,
                    ),
                    PremiumHeroMetric(
                      label: 'Total tax',
                      value: AppFormatters.compactCurrency(totalTax, currency: displayCurrency),
                      accent: const Color(0xFFF6C875),
                      icon: Icons.receipt_long_rounded,
                    ),
                    PremiumHeroMetric(
                      label: 'Savings rate',
                      value: '${(savingsRate * 100).round()}%',
                      accent: AppColors.brightGold,
                      icon: Icons.savings_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _statGrid(
                  income: income,
                  expense: expense,
                  totalTax: totalTax,
                  balance: balance,
                  savingsRate: savingsRate,
                  fileCount: statements.length,
                  currency: displayCurrency,
                ),
                const SizedBox(height: 28),
                MuallimSectionHeader(
                  title: 'File Uploads & Table Scanner',
                  subtitle: 'Upload PDF, Excel, CSV or other files — stored with timestamp & full table view',
                ),
                const SizedBox(height: 14),
                const StatementUploadSection(),
                const SizedBox(height: 28),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MuallimSectionHeader(
                              title: 'Spending breakdown',
                              subtitle: 'Where your money went this month',
                              action: 'Categories',
                              onAction: () => context.push('${AppRoutes.personal}/categories'),
                            ),
                            const SizedBox(height: 14),
                            _spendingCard(sorted, expense),
                            const SizedBox(height: 28),
                            MuallimSectionHeader(
                              title: 'Recent transactions',
                              action: 'View all',
                              onAction: () => context.push('${AppRoutes.personal}/history'),
                            ),
                            const SizedBox(height: 14),
                            _recentList(context, recent),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      SizedBox(
                        width: 360,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MuallimSectionHeader(
                              title: 'Quick actions',
                              action: 'Reports',
                              onAction: () => context.push('${AppRoutes.personal}/reports'),
                            ),
                            const SizedBox(height: 14),
                            _quickActions(context),
                            const SizedBox(height: 28),
                            MuallimSectionHeader(title: 'Savings health'),
                            const SizedBox(height: 14),
                            _healthCard(savingsRate, sorted),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  MuallimSectionHeader(
                    title: 'Spending breakdown',
                    subtitle: 'Where your money went this month',
                    action: 'Categories',
                    onAction: () => context.push('${AppRoutes.personal}/categories'),
                  ),
                  const SizedBox(height: 14),
                  _spendingCard(sorted, expense),
                  const SizedBox(height: 28),
                  MuallimSectionHeader(
                    title: 'Quick actions',
                    action: 'Reports',
                    onAction: () => context.push('${AppRoutes.personal}/reports'),
                  ),
                  const SizedBox(height: 14),
                  _quickActions(context),
                  const SizedBox(height: 28),
                  MuallimSectionHeader(title: 'Savings health'),
                  const SizedBox(height: 14),
                  _healthCard(savingsRate, sorted),
                  const SizedBox(height: 28),
                  MuallimSectionHeader(
                    title: 'Recent transactions',
                    action: 'View all',
                    onAction: () => context.push('${AppRoutes.personal}/history'),
                  ),
                  const SizedBox(height: 14),
                  _recentList(context, recent),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _statGrid({
    required double income,
    required double expense,
    required double totalTax,
    required double balance,
    required double savingsRate,
    required int fileCount,
    required String currency,
  }) {
    final cards = [
      PremiumStatCard(
        label: 'Total balance',
        value: AppFormatters.compactCurrency(balance, currency: currency),
        icon: Icons.account_balance_wallet_outlined,
        accent: AppColors.primaryGold,
        trend: '$fileCount file(s)',
        caption: 'Uploaded & stored',
      ),
      PremiumStatCard(
        label: 'Total income',
        value: AppFormatters.compactCurrency(income, currency: currency),
        icon: Icons.south_west_rounded,
        accent: AppColors.success,
        trend: 'Live',
        caption: 'Ledger & scanned inflows',
      ),
      PremiumStatCard(
        label: 'Total expenses',
        value: AppFormatters.compactCurrency(expense, currency: currency),
        icon: Icons.north_east_rounded,
        accent: AppColors.error,
        trend: '${(savingsRate * 100).round()}% saved',
        trendPositive: savingsRate >= 0.25,
        caption: savingsRate > 0.5 ? 'Below budget' : 'Tracked expenses',
      ),
      PremiumStatCard(
        label: 'Total tax',
        value: AppFormatters.compactCurrency(totalTax, currency: currency),
        icon: Icons.receipt_long_outlined,
        accent: AppColors.warning,
        trend: 'Tax',
        caption: 'Extracted & tax entries',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 860
            ? 4
            : constraints.maxWidth >= 340
                ? 2
                : 1;
        const spacing = 12.0;
        final width = (constraints.maxWidth - (spacing * (columns - 1))) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [for (final card in cards) SizedBox(width: width, child: card)],
        );
      },
    );
  }

  Widget _spendingCard(List<MapEntry<String, double>> sorted, double total) {
    final colors = [AppColors.primaryGold, AppColors.info, AppColors.success, AppColors.warning, AppColors.error];
    final top = sorted.take(4).toList();
    final otherAmount = sorted.skip(4).fold(0.0, (s, e) => s + e.value);
    final slices = <(String, double)>[
      for (final e in top) (e.key, e.value),
      if (otherAmount > 0) ('Other', otherAmount),
    ];
    if (slices.isEmpty) {
      slices.add(('No expenses', 1));
    }
    final spent = total == 0 ? 1.0 : total;

    return MuallimCard(
      padding: const EdgeInsets.all(22),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontal = constraints.maxWidth >= 560;

          final chart = SizedBox(
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 3,
                    centerSpaceRadius: 58,
                    startDegreeOffset: -90,
                    sections: [
                      for (var i = 0; i < slices.length; i++)
                        PieChartSectionData(
                          value: slices[i].$2,
                          color: colors[i % colors.length],
                          radius: 42,
                          showTitle: slices[i].$2 / spent >= 0.08,
                          title: '${((slices[i].$2 / spent) * 100).round()}%',
                          titleStyle: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'TOTAL SPENT',
                      style: TextStyle(color: AppColors.mutedText, fontSize: 8.5, fontWeight: FontWeight.w700, letterSpacing: 1.2),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      AppFormatters.compactCurrency(total),
                      style: const TextStyle(color: AppColors.primaryText, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                    ),
                  ],
                ),
              ],
            ),
          );

          final legend = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < slices.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: colors[i % colors.length],
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          slices[i].$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.secondaryText, fontSize: 12.5, fontWeight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppFormatters.compactCurrency(slices[i].$2),
                        style: const TextStyle(color: AppColors.primaryText, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 38,
                        child: Text(
                          '${((slices[i].$2 / spent) * 100).round()}%',
                          textAlign: TextAlign.right,
                          style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );

          return horizontal
              ? Row(
                  children: [
                    Expanded(child: chart),
                    const SizedBox(width: 24),
                    Expanded(child: legend),
                  ],
                )
              : Column(
                  children: [
                    chart,
                    const SizedBox(height: 18),
                    legend,
                  ],
                );
        },
      ),
    );
  }

  Widget _quickActions(BuildContext context) {
    return Column(
      children: [
        PremiumActionTile(
          title: 'Add expense',
          subtitle: 'Record a personal purchase',
          icon: Icons.add_card_rounded,
          accent: AppColors.error,
          onTap: () => context.push('${AppRoutes.personal}/add?type=expense'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Add income',
          subtitle: 'Log salary or consulting',
          icon: Icons.south_west_rounded,
          accent: AppColors.success,
          onTap: () => context.push('${AppRoutes.personal}/add?type=income'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Transaction history',
          subtitle: 'Browse every entry',
          icon: Icons.history_rounded,
          accent: AppColors.info,
          onTap: () => context.push('${AppRoutes.personal}/history'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Budget planner',
          subtitle: 'Set and track budgets',
          icon: Icons.pie_chart_outline_rounded,
          accent: AppColors.primaryGold,
          onTap: () => context.push('${AppRoutes.personal}/budget'),
        ),
      ],
    );
  }

  Widget _healthCard(double savingsRate, List<MapEntry<String, double>> sorted) {
    final percent = (savingsRate * 100).round();
    final rating = savingsRate >= 0.5 ? 'Excellent' : savingsRate >= 0.25 ? 'Healthy' : 'Watch';
    final ratingColor = savingsRate >= 0.5 ? AppColors.success : savingsRate >= 0.25 ? AppColors.warning : AppColors.error;
    final topCategory = sorted.isNotEmpty ? sorted.first.key : '—';

    return MuallimCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$percent%',
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1.2, color: AppColors.primaryText),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: ratingColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    rating,
                    style: TextStyle(color: ratingColor, fontSize: 10.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Of monthly income retained',
            style: TextStyle(color: AppColors.mutedText, fontSize: 12),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Container(height: 9, color: AppColors.elevatedCard),
                FractionallySizedBox(
                  widthFactor: savingsRate.clamp(0.02, 1.0),
                  child: Container(
                    height: 9,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.lightGold, AppColors.primaryGold, AppColors.secondaryGold],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Divider(color: AppColors.borderSoft, height: 1),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Top category', style: TextStyle(color: AppColors.mutedText, fontSize: 10.5, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 5),
                    Text(
                      topCategory,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.primaryText),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: AppColors.borderSoft,
                margin: const EdgeInsets.symmetric(horizontal: 12),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Categories', style: TextStyle(color: AppColors.mutedText, fontSize: 10.5, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 5),
                    Text(
                      sorted.length.toString(),
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.primaryText),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _recentList(BuildContext context, List<MoneyTransaction> recent) {
    return Column(
      children: recent.take(6).map((t) {
        final isIncome = t.type == TransactionType.income;
        final color = isIncome ? AppColors.success : AppColors.error;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: MuallimCard(
            onTap: () => context.push('${AppRoutes.personal}/transaction/${t.id}'),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withValues(alpha: 0.14)),
                  ),
                  child: Icon(isIncome ? Icons.south_west_rounded : Icons.north_east_rounded, color: color, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                      const SizedBox(height: 3),
                      Text(
                        '${t.category}  ·  ${AppFormatters.date(t.date)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${isIncome ? '+' : '−'}${AppFormatters.currency(t.amount, currency: t.currency)}',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: color),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _GoldPill extends StatelessWidget {
  const _GoldPill({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            gradient: AppColors.goldGradient,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppShadows.goldGlow(alpha: 0.20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: const Color(0xFF171104)),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: Color(0xFF171104), fontSize: 12.5, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
