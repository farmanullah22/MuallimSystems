import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_shadows.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../data/services/financial_calculator.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';
import '../../../shared/widgets/premium_hero_card.dart';
import '../../../shared/widgets/premium_page_header.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _period = 'Monthly';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final currency = state.settings.baseCurrency;
    final personalIncome = FinancialCalculator.income(state);
    final personalExpense = FinancialCalculator.expense(state);
    final companyIncome = FinancialCalculator.income(state, company: true);
    final companyExpense = FinancialCalculator.expense(state, company: true);
    final soldIds = state.vehicles.where((v) => v.isSold).map((v) => v.id).toSet();
    final tradingExpenses = state.vehicleExpenses
        .where((e) => soldIds.contains(e.vehicleId))
        .fold<double>(0, (sum, e) => sum + FinancialCalculator.vehicleExpense(state, e));
    final tradingInvestment = state.vehicles
        .where((v) => !v.isSold)
        .fold<double>(0, (sum, v) => sum + FinancialCalculator.vehicleCost(state, v));
    final tradingProfit = state.vehicles
            .where((v) => v.isSold)
            .fold<double>(0, (sum, v) => sum + FinancialCalculator.vehicleProfit(state, v)) -
        tradingExpenses;

    final totalIncome = personalIncome + companyIncome;
    final totalExpenses = personalExpense + companyExpense;
    final totalBalance = totalIncome - totalExpenses + tradingProfit;
    final recent = [...state.personalTransactions, ...state.companyTransactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    final companyIds = state.companyTransactions.map((t) => t.id).toSet();
    final missingRates = FinancialCalculator.missingRateCount(state);
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final trend = _trend(state, _period);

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
                  eyebrow: 'Consolidated workspace',
                  title: '$greeting, ${state.settings.ownerName.trim().isEmpty ? 'Muallim' : state.settings.ownerName.trim().split(' ').first}',
                  subtitle:
                      '${AppFormatters.date(DateTime.now())}   ·   Personal, company & trading in one view',
                  onProfileTap: () => context.push('${AppRoutes.more}/profile'),
                  onNotificationsTap: () => context.push('/notifications'),
                  actions: [
                    _HeaderAction(
                      label: 'New entry',
                      icon: Icons.add_rounded,
                      onTap: () => context.push('${AppRoutes.personal}/add?type=expense'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (missingRates > 0)
                  MuallimCard(
                    borderColor: AppColors.warning.withValues(alpha: 0.5),
                    padding: const EdgeInsets.all(14),
                    onTap: () => context.push('${AppRoutes.more}/exchange-rates'),
                    child: Row(
                      children: [
                        const Icon(Icons.currency_exchange, color: AppColors.warning),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$missingRates record(s) cannot be converted to $currency '
                            'because an exchange rate is missing. Add the required rate.',
                            style: const TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, size: 18),
                      ],
                    ),
                  ),
                if (missingRates > 0) const SizedBox(height: 14),
                PremiumHeroCard(
                  label: 'Total consolidated balance',
                  value: AppFormatters.currency(totalBalance, currency: currency),
                  badge: 'Local data',
                  caption:
                      'Personal  ·  Muallim System  ·  Muallim Trading  ·  $currency',
                  icon: Icons.account_balance_rounded,
                  footer: [
                    PremiumHeroMetric(
                      label: 'Income',
                      value: AppFormatters.compactCurrency(totalIncome, currency: currency),
                      accent: const Color(0xFF7FD6B2),
                      icon: Icons.south_west_rounded,
                    ),
                    PremiumHeroMetric(
                      label: 'Expenses',
                      value: AppFormatters.compactCurrency(totalExpenses, currency: currency),
                      accent: const Color(0xFFF0A3A3),
                      icon: Icons.north_east_rounded,
                    ),
                    PremiumHeroMetric(
                      label: 'Trading profit',
                      value: AppFormatters.compactCurrency(tradingProfit, currency: currency),
                      accent: AppColors.brightGold,
                      icon: Icons.trending_up_rounded,
                    ),
                  ],
                ),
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
                              title: 'Business modules',
                              subtitle: 'Performance across your operations',
                              action: 'Reports',
                              onAction: () => context.push('${AppRoutes.more}/reports'),
                            ),
                            const SizedBox(height: 14),
                            _moduleCard(
                              context,
                              title: 'Personal',
                              subtitle: 'Balance, income and expenses',
                              icon: Icons.account_balance_wallet_outlined,
                              accent: AppColors.info,
                              metrics: [
                                ('Balance', AppFormatters.compactCurrency(personalIncome - personalExpense, currency: currency)),
                                ('Income', AppFormatters.compactCurrency(personalIncome, currency: currency)),
                                ('Expenses', AppFormatters.compactCurrency(personalExpense, currency: currency)),
                              ],
                              onTap: () => context.go(AppRoutes.personal),
                            ),
                            const SizedBox(height: 12),
                            _moduleCard(
                              context,
                              title: 'Muallim System',
                              subtitle: 'Company operations and payroll',
                              icon: Icons.business_center_outlined,
                              accent: AppColors.primaryGold,
                              metrics: [
                                ('Balance', AppFormatters.compactCurrency(companyIncome - companyExpense, currency: currency)),
                                ('Income', AppFormatters.compactCurrency(companyIncome, currency: currency)),
                                ('Expenses', AppFormatters.compactCurrency(companyExpense, currency: currency)),
                              ],
                              onTap: () => context.go(AppRoutes.system),
                            ),
                            const SizedBox(height: 12),
                            _moduleCard(
                              context,
                              title: 'Muallim Trading',
                              subtitle: 'Vehicle trading and shipment performance',
                              icon: Icons.directions_car_filled_outlined,
                              accent: AppColors.success,
                              metrics: [
                                ('In stock', AppFormatters.compactCurrency(tradingInvestment, currency: currency)),
                                ('Sold expenses', AppFormatters.compactCurrency(tradingExpenses, currency: currency)),
                                ('Profit', AppFormatters.compactCurrency(tradingProfit, currency: currency)),
                              ],
                              onTap: () => context.go(AppRoutes.trading),
                              highlightLast: true,
                            ),
                            const SizedBox(height: 28),
                            _cashFlowCard(state, trend, currency),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      SizedBox(
                        width: 360,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const MuallimSectionHeader(
                              title: 'Quick actions',
                              subtitle: 'Jump straight back in',
                            ),
                            const SizedBox(height: 14),
                            _quickActions(context),
                            const SizedBox(height: 28),
                            MuallimSectionHeader(
                              title: 'Recent activity',
                              action: 'See all',
                              onAction: () => context.push('${AppRoutes.personal}/history'),
                            ),
                            const SizedBox(height: 14),
                            _recentList(state, recent, companyIds, currency),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  MuallimSectionHeader(
                    title: 'Business modules',
                    subtitle: 'Performance across your operations',
                    action: 'Reports',
                    onAction: () => context.push('${AppRoutes.more}/reports'),
                  ),
                  const SizedBox(height: 14),
                  _moduleCard(
                    context,
                    title: 'Personal',
                    subtitle: 'Balance, income and expenses',
                    icon: Icons.account_balance_wallet_outlined,
                    accent: AppColors.info,
                    metrics: [
                      ('Balance', AppFormatters.compactCurrency(personalIncome - personalExpense, currency: currency)),
                      ('Income', AppFormatters.compactCurrency(personalIncome, currency: currency)),
                      ('Expenses', AppFormatters.compactCurrency(personalExpense, currency: currency)),
                    ],
                    onTap: () => context.go(AppRoutes.personal),
                  ),
                  const SizedBox(height: 12),
                  _moduleCard(
                    context,
                    title: 'Muallim System',
                    subtitle: 'Company operations and payroll',
                    icon: Icons.business_center_outlined,
                    accent: AppColors.primaryGold,
                    metrics: [
                      ('Balance', AppFormatters.compactCurrency(companyIncome - companyExpense, currency: currency)),
                      ('Income', AppFormatters.compactCurrency(companyIncome, currency: currency)),
                      ('Expenses', AppFormatters.compactCurrency(companyExpense, currency: currency)),
                    ],
                    onTap: () => context.go(AppRoutes.system),
                  ),
                  const SizedBox(height: 12),
                  _moduleCard(
                    context,
                    title: 'Muallim Trading',
                    subtitle: 'Vehicle trading and shipment performance',
                    icon: Icons.directions_car_filled_outlined,
                    accent: AppColors.success,
                    metrics: [
                      ('In stock', AppFormatters.compactCurrency(tradingInvestment, currency: currency)),
                      ('Sold expenses', AppFormatters.compactCurrency(tradingExpenses, currency: currency)),
                      ('Profit', AppFormatters.compactCurrency(tradingProfit, currency: currency)),
                    ],
                    onTap: () => context.go(AppRoutes.trading),
                    highlightLast: true,
                  ),
                  const SizedBox(height: 28),
                  _cashFlowCard(state, trend, currency),
                  const SizedBox(height: 28),
                  const MuallimSectionHeader(
                    title: 'Quick actions',
                    subtitle: 'Jump straight back in',
                  ),
                  const SizedBox(height: 14),
                  _quickActions(context),
                  const SizedBox(height: 28),
                  MuallimSectionHeader(
                    title: 'Recent activity',
                    action: 'See all',
                    onAction: () => context.push('${AppRoutes.personal}/history'),
                  ),
                  const SizedBox(height: 14),
                  _recentList(state, recent, companyIds, currency),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  List<_TrendPoint> _trend(AppState state, String period) {
    final now = DateTime.now();
    final starts = <DateTime>[];
    for (var i = 5; i >= 0; i--) {
      if (period == 'Weekly') {
        final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i * 7));
        starts.add(day.subtract(Duration(days: day.weekday - 1)));
      } else if (period == 'Yearly') {
        starts.add(DateTime(now.year - i));
      } else {
        starts.add(DateTime(now.year, now.month - i));
      }
    }

    DateTime endOf(DateTime start, int index) {
      final next = index + 1 < starts.length
          ? starts[index + 1]
          : period == 'Weekly'
              ? start.add(const Duration(days: 7))
              : period == 'Yearly'
                  ? DateTime(start.year + 1)
                  : DateTime(start.year, start.month + 1);
      return next;
    }

    final points = <_TrendPoint>[];
    for (var i = 0; i < starts.length; i++) {
      final start = starts[i];
      final end = endOf(start, i);
      var income = 0.0;
      var expense = 0.0;
      for (final tx in state.allTransactions) {
        if (tx.date.isBefore(start) || !tx.date.isBefore(end)) continue;
        final amount = FinancialCalculator.transaction(state, tx);
        if (tx.type == TransactionType.income) {
          income += amount;
        } else {
          expense += amount;
        }
      }
      points.add(_TrendPoint(date: start, income: income, expense: expense));
    }
    return points;
  }

  Widget _moduleCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accent,
    required List<(String, String)> metrics,
    required VoidCallback onTap,
    bool highlightLast = false,
  }) {
    return MuallimCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontal = constraints.maxWidth >= 640;

          final header = Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accent.withValues(alpha: 0.16)),
                ),
                child: Icon(icon, color: accent, size: 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.toUpperCase(),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: AppColors.primaryText),
                    ),
                    const SizedBox(height: 3),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.mutedText, fontSize: 12)),
                  ],
                ),
              ),
            ],
          );

          final metricsBox = Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderSoft.withValues(alpha: 0.7)),
            ),
            child: Row(
              children: [
                for (var i = 0; i < metrics.length; i++) ...[
                  if (i > 0)
                    Container(
                      width: 1,
                      height: 30,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: AppColors.borderSoft,
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          metrics[i].$1.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.mutedText, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1.0),
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            metrics[i].$2,
                            maxLines: 1,
                            style: TextStyle(
                              color: highlightLast && i == metrics.length - 1 ? AppColors.success : AppColors.primaryText,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );

          return Padding(
            padding: const EdgeInsets.all(18),
            child: horizontal
                ? Row(
                    children: [
                      Expanded(child: header),
                      const SizedBox(width: 18),
                      SizedBox(width: 320, child: metricsBox),
                      const SizedBox(width: 14),
                      _ArrowCircle(accent: accent),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      header,
                      const SizedBox(height: 16),
                      metricsBox,
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _cashFlowCard(AppState state, List<_TrendPoint> trend, String currency) {
    final maxValue = trend.fold<double>(
      0,
      (max, p) => math.max(max, math.max(p.income, p.expense)),
    );
    final maxY = maxValue <= 0 ? 1.0 : maxValue * 1.2;
    final hasData = maxValue > 0;
    final lastNet = trend.isEmpty ? 0.0 : trend.last.income - trend.last.expense;
    final previousNet = trend.length < 2
        ? 0.0
        : trend[trend.length - 2].income - trend[trend.length - 2].expense;
    final growth = previousNet.abs() < 0.01
        ? null
        : ((lastNet - previousNet) / previousNet.abs()) * 100;

    return MuallimCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Cash flow overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primaryText, letterSpacing: -0.3)),
                    const SizedBox(height: 3),
                    Text(
                      '${_period == 'Weekly' ? 'Last six weeks' : _period == 'Yearly' ? 'Last six years' : 'Last six months'} income vs. expense in $currency',
                      style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderSoft),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _period,
                    isDense: true,
                    borderRadius: BorderRadius.circular(12),
                    dropdownColor: AppColors.cardBackground,
                    iconEnabledColor: AppColors.mutedText,
                    style: const TextStyle(color: AppColors.primaryText, fontSize: 12, fontWeight: FontWeight.w500),
                    items: const ['Weekly', 'Monthly', 'Yearly'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setState(() => _period = v ?? 'Monthly'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          if (!hasData)
            SizedBox(
              height: 180,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.show_chart_rounded, color: AppColors.mutedText, size: 34),
                    const SizedBox(height: 10),
                    Text(
                      'No income or expenses in this period.',
                      style: const TextStyle(color: AppColors.mutedText),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => context.push('${AppRoutes.personal}/add?type=expense'),
                      child: const Text('Add the first entry'),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 240,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxY / 4,
                    getDrawingHorizontalLine: (_) => FlLine(color: AppColors.borderSoft.withValues(alpha: 0.65), strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 62,
                        interval: maxY / 4,
                        getTitlesWidget: (v, _) => Text(
                          AppFormatters.compactCurrency(v, currency: currency),
                          style: const TextStyle(color: AppColors.mutedText, fontSize: 9),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          final i = v.toInt();
                          if (i < 0 || i >= trend.length) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              _label(trend[i].date),
                              style: const TextStyle(color: AppColors.mutedText, fontSize: 9),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => AppColors.ink,
                      tooltipBorder: const BorderSide(color: AppColors.inkBorder),
                      getTooltipItems: (spots) => spots
                          .map((s) => LineTooltipItem(
                                AppFormatters.currency(s.y, currency: currency),
                                TextStyle(color: s.bar.color ?? AppColors.primaryGold, fontWeight: FontWeight.w700, fontSize: 12),
                              ))
                          .toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < trend.length; i++)
                          FlSpot(i.toDouble(), trend[i].income),
                      ],
                      isCurved: true,
                      color: AppColors.success,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [AppColors.success.withValues(alpha: 0.16), AppColors.success.withValues(alpha: 0.0)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < trend.length; i++)
                          FlSpot(i.toDouble(), trend[i].expense),
                      ],
                      isCurved: true,
                      color: AppColors.primaryGold,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [AppColors.primaryGold.withValues(alpha: 0.12), AppColors.primaryGold.withValues(alpha: 0.0)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              const _Legend(color: AppColors.success, label: 'Income'),
              const SizedBox(width: 20),
              const _Legend(color: AppColors.primaryGold, label: 'Expenses'),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: growth != null && growth >= 0
                      ? AppColors.successSoft
                      : AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  growth == null
                      ? 'No prior comparison'
                      : 'Net ${growth >= 0 ? '+' : ''}${growth.toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: growth != null && growth >= 0 ? AppColors.success : AppColors.warning,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _label(DateTime date) {
    if (_period == 'Weekly') return AppFormatters.shortDate(date);
    if (_period == 'Yearly') return DateFormat('yyyy').format(date);
    return DateFormat('MMM').format(date);
  }

  Widget _quickActions(BuildContext context) {
    final actions = [
      ('Add expense', Icons.add_card_rounded, AppColors.info, () => context.push('${AppRoutes.personal}/add?type=expense')),
      ('Add employee', Icons.person_add_alt_1_rounded, AppColors.primaryGold, () => context.push('${AppRoutes.system}/employees/add')),
      ('Add vehicle', Icons.directions_car_rounded, AppColors.success, () => context.push('${AppRoutes.trading}/cars/add')),
      ('View reports', Icons.bar_chart_rounded, AppColors.secondaryGold, () => context.push('${AppRoutes.more}/reports')),
    ];

    return Column(
      children: [
        for (var i = 0; i < actions.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _quickTile(actions[i].$1, actions[i].$2, actions[i].$3, actions[i].$4)),
              const SizedBox(width: 12),
              Expanded(child: _quickTile(actions[i + 1].$1, actions[i + 1].$2, actions[i + 1].$3, actions[i + 1].$4)),
            ],
          ),
        ],
      ],
    );
  }

  Widget _quickTile(String label, IconData icon, Color accent, VoidCallback onTap) {
    return MuallimCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: SizedBox(
        height: 72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: accent.withValues(alpha: 0.16)),
                  ),
                  child: Icon(icon, color: accent, size: 17),
                ),
                const Spacer(),
                const Icon(Icons.arrow_outward_rounded, size: 15, color: AppColors.mutedText),
              ],
            ),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: AppColors.primaryText, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recentList(
    AppState state,
    List<MoneyTransaction> recent,
    Set<String> companyIds,
    String currency,
  ) {
    if (recent.isEmpty) {
      return MuallimCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.receipt_long_outlined, color: AppColors.mutedText, size: 30),
            const SizedBox(height: 8),
            const Text(
              'No transactions yet',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.push('${AppRoutes.personal}/add?type=expense'),
              child: const Text('Add your first entry'),
            ),
          ],
        ),
      );
    }
    return Column(
      children: recent.take(5).map((t) {
        final isIncome = t.type == TransactionType.income;
        final isCompany = companyIds.contains(t.id);
        final color = isIncome ? AppColors.success : AppColors.error;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: MuallimCard(
            onTap: isCompany
                ? () => context.push('${AppRoutes.system}/expenses')
                : () => context.push('${AppRoutes.personal}/transaction/${t.id}'),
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
                        '${isCompany ? 'Company' : 'Personal'}  ·  ${t.category}  ·  ${AppFormatters.shortDate(t.date)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${isIncome ? '+' : '−'}${AppFormatters.currency(FinancialCalculator.transaction(state, t), currency: currency)}',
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

class _TrendPoint {
  const _TrendPoint({
    required this.date,
    required this.income,
    required this.expense,
  });

  final DateTime date;
  final double income;
  final double expense;
}

class _ArrowCircle extends StatelessWidget {
  const _ArrowCircle({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        shape: BoxShape.circle,
        border: Border.all(color: accent.withValues(alpha: 0.16)),
      ),
      child: Icon(Icons.arrow_forward_rounded, size: 15, color: accent),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({required this.label, required this.icon, required this.onTap});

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

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    );
  }
}
