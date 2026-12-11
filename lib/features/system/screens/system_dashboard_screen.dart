import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_shadows.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../data/services/financial_calculator.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';
import '../../../shared/widgets/muallim_status_badge.dart';
import '../../../shared/widgets/premium_action_tile.dart';
import '../../../shared/widgets/premium_hero_card.dart';
import '../../../shared/widgets/premium_page_header.dart';
import '../../../shared/widgets/premium_stat_card.dart';

class SystemDashboardScreen extends ConsumerWidget {
  const SystemDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final currency = state.settings.baseCurrency;
    final employees = state.employees;
    final active = employees.where((e) => e.status.toLowerCase() == 'active').length;
    final onLeave = employees.where((e) => e.status.toLowerCase().contains('leave')).length;
    final inactive = employees.length - active - onLeave;
    final income = FinancialCalculator.income(state, company: true);
    final expenses = FinancialCalculator.expense(state, company: true);
    final net = income - expenses;
    final records = [...state.payrollRecords]
      ..sort((a, b) => b.date.compareTo(a.date));
    final current = records
        .where((r) => r.status != 'Cancelled' && r.status != 'Draft')
        .firstOrNull;
    final payroll = current != null
        ? FinancialCalculator.payroll(state, current)
        : employees
            .where((e) => e.status.toLowerCase() == 'active')
            .fold<double>(0, (sum, e) => sum + e.netSalary);
    final missingRates = FinancialCalculator.missingRateCount(state);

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
                  eyebrow: 'Company operations',
                  title: 'Business command center',
                  subtitle: 'People, payroll, documents and company finance — running in one place',
                  avatarText: 'MS',
                  onProfileTap: () => context.push('${AppRoutes.more}/profile'),
                  onNotificationsTap: () => context.push('/notifications'),
                  actions: [
                    _GoldPill(
                      label: 'Run payroll',
                      icon: Icons.play_arrow_rounded,
                      onTap: () => context.push('${AppRoutes.system}/payroll/generate'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (missingRates > 0) ...[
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
                            'because an exchange rate is missing.',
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
                  const SizedBox(height: 14),
                ],
                PremiumHeroCard(
                  label: 'Company net position',
                  value: AppFormatters.currency(net, currency: currency),
                  badge: 'Local data',
                  caption: 'Muallim System  ·  ${AppFormatters.monthYear(DateTime.now())}  ·  $currency',
                  icon: Icons.business_center_rounded,
                  footer: [
                    PremiumHeroMetric(
                      label: 'Income',
                      value: AppFormatters.compactCurrency(income, currency: currency),
                      accent: const Color(0xFF7FD6B2),
                      icon: Icons.south_west_rounded,
                    ),
                    PremiumHeroMetric(
                      label: 'Expenses',
                      value: AppFormatters.compactCurrency(expenses, currency: currency),
                      accent: const Color(0xFFF0A3A3),
                      icon: Icons.north_east_rounded,
                    ),
                    PremiumHeroMetric(
                      label: 'Payroll',
                      value: AppFormatters.compactCurrency(payroll, currency: currency),
                      accent: AppColors.brightGold,
                      icon: Icons.payments_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _statGrid(
                  employees: employees.length,
                  active: active,
                  onLeave: onLeave,
                  inactive: inactive,
                  payroll: payroll,
                  net: net,
                  income: income,
                  currency: currency,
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
                              title: 'Payroll',
                              subtitle: 'Current cycle and payment progress',
                              action: 'Open payroll',
                              onAction: () => context.push('${AppRoutes.system}/payroll'),
                            ),
                            const SizedBox(height: 14),
                            if (current != null) _payrollCard(context, state, current, currency) else _emptyCard(context, 'No payroll records yet', 'Generate your first payroll run to see it here.', 'Open payroll', () => context.push('${AppRoutes.system}/payroll')),
                            const SizedBox(height: 28),
                            MuallimSectionHeader(
                              title: 'Team',
                              subtitle: '${employees.length} people across ${employees.map((e) => e.department).toSet().length} departments',
                              action: 'All employees',
                              onAction: () => context.push('${AppRoutes.system}/employees'),
                            ),
                            const SizedBox(height: 14),
                ...employees.take(4).map((e) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _employeeTile(context, e, currency),
                                )),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      SizedBox(
                        width: 360,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const MuallimSectionHeader(title: 'Quick access', subtitle: 'Company tools'),
                            const SizedBox(height: 14),
                            _quickAccess(context),
                            const SizedBox(height: 28),
                            MuallimSectionHeader(
                              title: 'Company finance',
                              action: 'Expenses',
                              onAction: () => context.push('${AppRoutes.system}/expenses'),
                            ),
                            const SizedBox(height: 14),
                            _financeCard(income: income, expenses: expenses, net: net, currency: currency),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  MuallimSectionHeader(
                    title: 'Quick access',
                    subtitle: 'Company tools',
                    action: 'Payroll',
                    onAction: () => context.push('${AppRoutes.system}/payroll'),
                  ),
                  const SizedBox(height: 14),
                  _quickAccess(context),
                  const SizedBox(height: 28),
                  MuallimSectionHeader(
                    title: 'Payroll',
                    subtitle: 'Current cycle and payment progress',
                    action: 'Open payroll',
                    onAction: () => context.push('${AppRoutes.system}/payroll'),
                  ),
                  const SizedBox(height: 14),
                  if (current != null) _payrollCard(context, state, current, currency) else _emptyCard(context, 'No payroll records yet', 'Generate your first payroll run to see it here.', 'Open payroll', () => context.push('${AppRoutes.system}/payroll')),
                  const SizedBox(height: 28),
                  MuallimSectionHeader(
                    title: 'Team',
                    subtitle: '${employees.length} people across ${employees.map((e) => e.department).toSet().length} departments',
                    action: 'All employees',
                    onAction: () => context.push('${AppRoutes.system}/employees'),
                  ),
                  const SizedBox(height: 14),
                  ...employees.take(4).map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                      child: _employeeTile(context, e, currency),
                      )),
                  const SizedBox(height: 18),
                  MuallimSectionHeader(
                    title: 'Company finance',
                    action: 'Expenses',
                    onAction: () => context.push('${AppRoutes.system}/expenses'),
                  ),
                  const SizedBox(height: 14),
                  _financeCard(income: income, expenses: expenses, net: net, currency: currency),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _statGrid({
    required int employees,
    required int active,
    required int onLeave,
    required int inactive,
    required double payroll,
    required double net,
    required double income,
    required String currency,
  }) {
    final margin = income <= 0 ? null : (net / income) * 100;
    final cards = [
      PremiumStatCard(
        label: 'Total employees',
        value: '$employees',
        icon: Icons.groups_outlined,
        accent: AppColors.info,
        trend: '$active active',
        caption: employees == 1 ? 'One person on record' : '$employees people on record',
      ),
      PremiumStatCard(
        label: 'Active employees',
        value: '$active',
        icon: Icons.verified_outlined,
        accent: AppColors.success,
        trend: onLeave > 0 ? '$onLeave on leave' : 'On duty',
        caption: inactive > 0 ? '$inactive inactive or former' : 'All active or on leave',
      ),
      PremiumStatCard(
        label: 'Payroll',
        value: AppFormatters.compactCurrency(payroll, currency: currency),
        icon: Icons.payments_outlined,
        accent: AppColors.primaryGold,
        trend: 'Recorded',
        caption: 'Latest payroll or active salary total',
      ),
      PremiumStatCard(
        label: 'Net profit',
        value: AppFormatters.compactCurrency(net, currency: currency),
        icon: Icons.trending_up_rounded,
        accent: AppColors.secondaryGold,
        trend: margin == null ? '—' : '${margin.toStringAsFixed(1)}%',
        caption: 'Company income minus expenses',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 860 ? 4 : 2;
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

  Widget _payrollCard(BuildContext context, AppState state, PayrollRecord record, String currency) {
    final net = FinancialCalculator.payroll(state, record);
    final paidRatio = record.netPayroll <= 0 ? 1.0 : (record.paidAmount / record.netPayroll).clamp(0.0, 1.0);
    final paid = net * paidRatio;
    final pending = net - paid;
    final progress = record.netPayroll == 0 ? 0.0 : (record.paidAmount / record.netPayroll).clamp(0.0, 1.0);
    final complete = progress >= 1;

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
                    Text(
                      record.period,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.primaryText, letterSpacing: -0.3),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${record.totalEmployees} employees  ·  ${AppFormatters.date(record.date)}',
                      style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              MuallimStatusBadge(label: record.status),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            AppFormatters.currency(net, currency: currency),
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1.0, color: AppColors.primaryText),
          ),
          const SizedBox(height: 3),
          const Text('Net payroll for this cycle', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Container(height: 9, color: AppColors.elevatedCard),
                FractionallySizedBox(
                  widthFactor: progress == 0 ? 0.02 : progress,
                  child: Container(
                    height: 9,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: complete
                            ? const [Color(0xFF7FD6B2), AppColors.success]
                            : const [AppColors.lightGold, AppColors.primaryGold, AppColors.secondaryGold],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Text(
                '${(progress * 100).round()}% paid',
                style: const TextStyle(color: AppColors.secondaryText, fontSize: 11, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                'Pending ${AppFormatters.currency(pending, currency: currency)}',
                style: TextStyle(
                  color: complete ? AppColors.success : AppColors.warning,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(color: AppColors.borderSoft, height: 1),
          const SizedBox(height: 14),
          _payrollRow('Gross salary', AppFormatters.currency(FinancialCalculator.amount(state, value: record.grossSalary * record.exchangeRate, from: record.baseCurrency, asOf: record.date), currency: currency)),
          const SizedBox(height: 9),
          _payrollRow('Deductions', '− ${AppFormatters.currency(FinancialCalculator.amount(state, value: record.totalDeductions * record.exchangeRate, from: record.baseCurrency, asOf: record.date), currency: currency)}'),
          const SizedBox(height: 9),
          _payrollRow('Paid to date', AppFormatters.currency(paid, currency: currency), color: AppColors.success),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.push('${AppRoutes.system}/payroll/${record.id}'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                side: const BorderSide(color: AppColors.borderSoft),
                foregroundColor: AppColors.primaryText,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Review payroll', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _payrollRow(String label, String value, {Color? color}) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: AppColors.mutedText, fontSize: 12))),
        Text(value, style: TextStyle(color: color ?? AppColors.primaryText, fontSize: 12.5, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _employeeTile(BuildContext context, Employee e, String currency) {
    final parts = e.name.trim().split(' ');
    final initials = parts.length >= 2 ? '${parts.first[0]}${parts.last[0]}' : e.name.substring(0, 1);
    final onLeave = e.status.toLowerCase().contains('leave');
    final accent = onLeave ? AppColors.warning : AppColors.primaryGold;

    return MuallimCard(
      onTap: () => context.push('${AppRoutes.system}/employees/${e.id}'),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: onLeave
                  ? const LinearGradient(colors: [AppColors.warningSoft, AppColors.surfaceSubtle])
                  : const LinearGradient(colors: [AppColors.softGoldBackground, AppColors.surfaceSubtle]),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: accent.withValues(alpha: 0.20)),
            ),
            child: Center(
              child: Text(
                initials.toUpperCase(),
                style: TextStyle(color: accent == AppColors.warning ? AppColors.warning : AppColors.brightGold, fontWeight: FontWeight.w800, fontSize: 13),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                const SizedBox(height: 3),
                Text('${e.designation}  ·  ${e.department}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                AppFormatters.compactCurrency(e.netSalary, currency: currency),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primaryText),
              ),
              const SizedBox(height: 5),
              MuallimStatusBadge(label: e.status),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickAccess(BuildContext context) {
    return Column(
      children: [
        PremiumActionTile(
          title: 'Employees',
          subtitle: 'Directory and profiles',
          icon: Icons.groups_2_outlined,
          accent: AppColors.info,
          onTap: () => context.push('${AppRoutes.system}/employees'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Payroll',
          subtitle: 'Runs, approvals and slips',
          icon: Icons.receipt_long_outlined,
          accent: AppColors.primaryGold,
          onTap: () => context.push('${AppRoutes.system}/payroll'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Documents',
          subtitle: 'Contracts and records',
          icon: Icons.description_outlined,
          accent: AppColors.secondaryGold,
          onTap: () => context.push('${AppRoutes.system}/documents'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Expenses',
          subtitle: 'Company spending',
          icon: Icons.request_quote_outlined,
          accent: AppColors.error,
          onTap: () => context.push('${AppRoutes.system}/expenses'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Reports',
          subtitle: 'System performance',
          icon: Icons.bar_chart_rounded,
          accent: AppColors.success,
          onTap: () => context.push('${AppRoutes.system}/reports'),
        ),
      ],
    );
  }

  Widget _financeCard({required double income, required double expenses, required double net, required String currency}) {
    final spentRatio = income <= 0 ? 0.0 : (expenses / income).clamp(0.0, 1.0);
    return MuallimCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Net company profit', style: TextStyle(color: AppColors.mutedText, fontSize: 11, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        AppFormatters.currency(net, currency: currency),
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.7, color: AppColors.success),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.successSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.15)),
                ),
                child: const Icon(Icons.trending_up_rounded, size: 18, color: AppColors.success),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                Expanded(
                  flex: (spentRatio * 100).round().clamp(1, 100).toInt(),
                  child: Container(
                    height: 9,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [AppColors.lightGold, AppColors.primaryGold]),
                    ),
                  ),
                ),
                Expanded(
                  flex: ((1 - spentRatio) * 100).round().clamp(1, 100).toInt(),
                  child: Container(height: 9, color: AppColors.elevatedCard),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(spentRatio * 100).round()}% of income spent this period',
            style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
          ),
          const SizedBox(height: 16),
          _payrollRow('Income', AppFormatters.currency(income, currency: currency), color: AppColors.success),
          const SizedBox(height: 9),
          _payrollRow('Expenses', AppFormatters.currency(expenses, currency: currency), color: AppColors.error),
        ],
      ),
    );
  }

  Widget _emptyCard(BuildContext context, String title, String message, String action, VoidCallback onTap) {
    return MuallimCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(color: AppColors.softGoldBackground, shape: BoxShape.circle),
            child: const Icon(Icons.receipt_long_outlined, color: AppColors.deepGold),
          ),
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.mutedText, fontSize: 12.5)),
          const SizedBox(height: 16),
          TextButton(onPressed: onTap, child: Text(action)),
        ],
      ),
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
