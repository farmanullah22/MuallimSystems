import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';

class PayrollDetailsScreen extends ConsumerWidget {
  const PayrollDetailsScreen({super.key, required this.payrollId});
  final String payrollId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final record = state.payrollRecords.where((r) => r.id == payrollId).firstOrNull ?? state.payrollRecords.first;
    return Scaffold(
      appBar: AppBar(title: const Text('Payroll Details')),
      body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
        MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(record.period, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8), MuallimStatusBadge(label: record.status),
          const SizedBox(height: 16),
          _row('Total Employees', '${record.totalEmployees}'),
          _row('Gross Salary', AppFormatters.currency(record.grossSalary)),
          _row('Deductions', AppFormatters.currency(record.totalDeductions)),
          _row('Net Salary', AppFormatters.currency(record.netPayroll)),
          _row('Paid Amount', AppFormatters.currency(record.paidAmount)),
          _row('Pending Amount', AppFormatters.currency(record.pendingAmount)),
        ])),
        const SizedBox(height: 16),
        const Text('Employee Salary Breakdown', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        ...state.employees.map((e) => Padding(padding: const EdgeInsets.only(bottom: 10), child: MuallimCard(onTap: () => context.push('${AppRoutes.system}/payroll/${record.id}/slip/${e.id}'), padding: const EdgeInsets.all(14), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e.name, style: const TextStyle(fontWeight: FontWeight.w600)), Text(e.employeeId, style: const TextStyle(color: AppColors.mutedText, fontSize: 12))])), Text(AppFormatters.currency(e.netSalary), style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.w700))])))),
      ]),
    );
  }
  Widget _row(String l, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Text(l, style: const TextStyle(color: AppColors.mutedText))), Text(v, style: const TextStyle(fontWeight: FontWeight.w600))]));
}
