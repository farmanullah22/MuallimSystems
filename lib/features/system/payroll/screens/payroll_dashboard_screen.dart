import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_shadows.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_section_header.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';
import '../../../../shared/widgets/premium_action_tile.dart';
import '../../../../shared/widgets/premium_hero_card.dart';
import '../../../../shared/widgets/premium_page_header.dart';
import '../../../../shared/widgets/premium_stat_card.dart';

class PayrollDashboardScreen extends ConsumerWidget {
  const PayrollDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(appStateProvider).payrollRecords;
    final records = [...all]..sort((a, b) => b.date.compareTo(a.date));
    final current = records.isEmpty ? null : records.first;
    final totalPaid = records.fold(0.0, (s, r) => s + r.paidAmount);
    final totalPending = records.fold(0.0, (s, r) => s + r.pendingAmount);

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
                  eyebrow: 'System  ·  Payroll',
                  title: 'Payroll dashboard',
                  subtitle: 'Run cycles, review amounts and keep every payment accounted for',
                  onProfileTap: () => context.push('${AppRoutes.more}/profile'),
                  onNotificationsTap: () => context.push('/notifications'),
                  actions: [
                    _RoundAction(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => context.canPop() ? context.pop() : context.go(AppRoutes.system),
                    ),
                    _GoldPill(
                      label: 'Generate payroll',
                      icon: Icons.upload_file_outlined,
                      onTap: () => context.push('${AppRoutes.system}/payroll/generate'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                PremiumHeroCard(
                  label: 'Net payroll · current cycle',
                  value: AppFormatters.currency(current?.netPayroll ?? 0),
                  badge: current?.status ?? 'No cycle',
                  caption: current == null
                      ? 'No payroll records yet'
                      : '${current.period}  ·  ${current.totalEmployees} employees',
                  icon: Icons.receipt_long_rounded,
                  footer: [
                    PremiumHeroMetric(
                      label: 'Gross salary',
                      value: AppFormatters.compactCurrency(current?.grossSalary ?? 0),
                      accent: AppColors.brightGold,
                      icon: Icons.payments_rounded,
                    ),
                    PremiumHeroMetric(
                      label: 'Deductions',
                      value: AppFormatters.compactCurrency(current?.totalDeductions ?? 0),
                      accent: const Color(0xFFF0A3A3),
                      icon: Icons.remove_circle_outline_rounded,
                    ),
                    PremiumHeroMetric(
                      label: 'Pending',
                      value: AppFormatters.compactCurrency(current?.pendingAmount ?? 0),
                      accent: const Color(0xFFF3CE8B),
                      icon: Icons.pending_actions_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 860 ? 4 : 2;
                    const spacing = 12.0;
                    final width = (constraints.maxWidth - (spacing * (columns - 1))) / columns;
                    final cards = [
                      PremiumStatCard(
                        label: 'Total employees',
                        value: '${current?.totalEmployees ?? 0}',
                        icon: Icons.people_outline_rounded,
                        accent: AppColors.info,
                        caption: 'On this cycle',
                      ),
                      PremiumStatCard(
                        label: 'Gross salary',
                        value: AppFormatters.compactCurrency(current?.grossSalary ?? 0),
                        icon: Icons.payments_outlined,
                        accent: AppColors.primaryGold,
                        caption: 'Before deductions',
                      ),
                      PremiumStatCard(
                        label: 'Paid to date',
                        value: AppFormatters.compactCurrency(totalPaid),
                        icon: Icons.check_circle_outline_rounded,
                        accent: AppColors.success,
                        caption: 'Across all cycles',
                      ),
                      PremiumStatCard(
                        label: 'Pending amount',
                        value: AppFormatters.compactCurrency(totalPending),
                        icon: Icons.pending_actions_outlined,
                        accent: AppColors.warning,
                        caption: 'Awaiting payment',
                      ),
                    ];
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [for (final c in cards) SizedBox(width: width, child: c)],
                    );
                  },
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
                              title: 'Payroll history',
                              subtitle: '${records.length} cycles recorded',
                              action: 'Generate',
                              onAction: () => context.push('${AppRoutes.system}/payroll/generate'),
                            ),
                            const SizedBox(height: 14),
                            if (records.isEmpty)
                              _emptyCard(context)
                            else
                              ...records.map((r) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _recordTile(context, r),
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
                            const MuallimSectionHeader(title: 'Current cycle'),
                            const SizedBox(height: 14),
                            if (current != null) _currentCard(context, current) else _emptyCard(context),
                            const SizedBox(height: 28),
                            const MuallimSectionHeader(title: 'Quick actions'),
                            const SizedBox(height: 14),
                            _quickActions(context),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  if (current != null) ...[
                    const MuallimSectionHeader(title: 'Current cycle'),
                    const SizedBox(height: 14),
                    _currentCard(context, current),
                    const SizedBox(height: 28),
                  ],
                  const MuallimSectionHeader(title: 'Quick actions'),
                  const SizedBox(height: 14),
                  _quickActions(context),
                  const SizedBox(height: 28),
                  MuallimSectionHeader(
                    title: 'Payroll history',
                    subtitle: '${records.length} cycles recorded',
                    action: 'Generate',
                    onAction: () => context.push('${AppRoutes.system}/payroll/generate'),
                  ),
                  const SizedBox(height: 14),
                  if (records.isEmpty)
                    _emptyCard(context)
                  else
                    ...records.map((r) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _recordTile(context, r),
                        )),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _currentCard(BuildContext context, PayrollRecord r) {
    final progress = r.netPayroll <= 0 ? 0.0 : (r.paidAmount / r.netPayroll).clamp(0.0, 1.0);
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
                    Text(r.period, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
                    const SizedBox(height: 3),
                    Text('${r.totalEmployees} employees  ·  ${AppFormatters.date(r.date)}', style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5)),
                  ],
                ),
              ),
              MuallimStatusBadge(label: r.status),
            ],
          ),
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
                      gradient: complete
                          ? const LinearGradient(colors: [Color(0xFF7FD6B2), AppColors.success])
                          : const LinearGradient(colors: [AppColors.lightGold, AppColors.primaryGold, AppColors.secondaryGold]),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Text('${(progress * 100).round()}% paid', style: const TextStyle(color: AppColors.secondaryText, fontSize: 11, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(AppFormatters.currency(r.pendingAmount), style: TextStyle(color: complete ? AppColors.success : AppColors.warning, fontSize: 11.5, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(color: AppColors.borderSoft, height: 1),
          const SizedBox(height: 14),
          _row('Gross salary', AppFormatters.currency(r.grossSalary)),
          const SizedBox(height: 9),
          _row('Deductions', '− ${AppFormatters.currency(r.totalDeductions)}'),
          const SizedBox(height: 9),
          _row('Net payroll', AppFormatters.currency(r.netPayroll)),
          const SizedBox(height: 9),
          _row('Paid', AppFormatters.currency(r.paidAmount), color: AppColors.success),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.push('${AppRoutes.system}/payroll/${r.id}'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                foregroundColor: AppColors.primaryText,
                side: const BorderSide(color: AppColors.borderSoft),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Review cycle', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recordTile(BuildContext context, PayrollRecord r) {
    final progress = r.netPayroll <= 0 ? 0.0 : (r.paidAmount / r.netPayroll).clamp(0.0, 1.0);
    return MuallimCard(
      onTap: () => context.push('${AppRoutes.system}/payroll/${r.id}'),
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.softGoldBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.16)),
            ),
            child: const Icon(Icons.receipt_long_outlined, color: AppColors.deepGold, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.period, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                const SizedBox(height: 3),
                Text(
                  '${r.totalEmployees} employees  ·  ${AppFormatters.date(r.date)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Stack(
                    children: [
                      Container(height: 5, color: AppColors.elevatedCard),
                      FractionallySizedBox(
                        widthFactor: progress == 0 ? 0.02 : progress,
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            gradient: progress >= 1
                                ? const LinearGradient(colors: [Color(0xFF7FD6B2), AppColors.success])
                                : const LinearGradient(colors: [AppColors.lightGold, AppColors.primaryGold]),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                AppFormatters.currency(r.netPayroll),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: AppColors.primaryText),
              ),
              const SizedBox(height: 6),
              MuallimStatusBadge(label: r.status),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? color}) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: AppColors.mutedText, fontSize: 12))),
        Text(value, style: TextStyle(color: color ?? AppColors.primaryText, fontSize: 12.5, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _quickActions(BuildContext context) {
    return Column(
      children: [
        PremiumActionTile(
          title: 'Generate payroll',
          subtitle: 'Upload or create a cycle',
          icon: Icons.upload_file_outlined,
          accent: AppColors.primaryGold,
          onTap: () => context.push('${AppRoutes.system}/payroll/generate'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Employees',
          subtitle: 'Review team and salaries',
          icon: Icons.groups_2_outlined,
          accent: AppColors.info,
          onTap: () => context.push('${AppRoutes.system}/employees'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Company expenses',
          subtitle: 'Spending and reimbursements',
          icon: Icons.request_quote_outlined,
          accent: AppColors.secondaryGold,
          onTap: () => context.push('${AppRoutes.system}/expenses'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Payroll reports',
          subtitle: 'System performance',
          icon: Icons.bar_chart_rounded,
          accent: AppColors.success,
          onTap: () => context.push('${AppRoutes.system}/reports'),
        ),
      ],
    );
  }

  Widget _emptyCard(BuildContext context) {
    return MuallimCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(color: AppColors.softGoldBackground, shape: BoxShape.circle),
            child: const Icon(Icons.receipt_long_outlined, color: AppColors.deepGold),
          ),
          const SizedBox(height: 14),
          const Text('No payroll cycles yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          const Text(
            'Generate your first payroll to see payment progress and history here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.mutedText, fontSize: 12.5, height: 1.45),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.push('${AppRoutes.system}/payroll/generate'),
              child: const Text('Generate payroll'),
            ),
          ),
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

class _RoundAction extends StatelessWidget {
  const _RoundAction({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardBackground,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.borderSoft),
          ),
          child: Icon(icon, size: 19, color: AppColors.primaryText),
        ),
      ),
    );
  }
}
