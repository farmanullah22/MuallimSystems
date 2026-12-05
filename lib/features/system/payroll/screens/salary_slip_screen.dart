import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../shared/widgets/muallim_card.dart';

class SalarySlipScreen extends ConsumerWidget {
  const SalarySlipScreen({super.key, required this.payrollId, required this.employeeId});
  final String payrollId;
  final String employeeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final emp = state.employees.where((e) => e.id == employeeId).firstOrNull ?? state.employees.first;
    final payroll = state.payrollRecords.where((r) => r.id == payrollId).firstOrNull ?? state.payrollRecords.first;
    return Scaffold(
      appBar: AppBar(title: const Text('Salary Slip'), actions: [IconButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Salary slip PDF exported (mock).'))), icon: const Icon(Icons.picture_as_pdf_outlined))]),
      body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
        MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Center(child: Text('MUALLIM GROUP', style: TextStyle(color: AppColors.primaryGold, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 1.2))),
          const Center(child: Text('Manage. Grow. Succeed.', style: TextStyle(color: AppColors.mutedText))),
          const SizedBox(height: 20),
          _row('Employee', emp.name), _row('Employee ID', emp.employeeId), _row('Designation', emp.designation), _row('Payroll Period', payroll.period), _row('Payment Date', AppFormatters.date(payroll.date)),
          const Divider(height: 28),
          const Text('Earnings', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          _row('Base Salary', AppFormatters.currency(emp.baseSalary)), _row('Allowances', AppFormatters.currency(emp.allowances)),
          const Divider(height: 28),
          const Text('Deductions', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          _row('Deductions', AppFormatters.currency(emp.deductions)),
          const Divider(height: 28),
          _row('Net Salary', AppFormatters.currency(emp.netSalary), highlight: true),
        ])),
      ]),
    );
  }
  Widget _row(String l, String v, {bool highlight = false}) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Text(l, style: TextStyle(color: highlight ? AppColors.primaryText : AppColors.mutedText, fontWeight: highlight ? FontWeight.w700 : FontWeight.w400))), Text(v, style: TextStyle(fontWeight: FontWeight.w700, color: highlight ? AppColors.primaryGold : AppColors.primaryText, fontSize: highlight ? 18 : 14))]));
}
