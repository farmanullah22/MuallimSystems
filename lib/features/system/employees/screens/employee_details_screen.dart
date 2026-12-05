import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_states.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';

class EmployeeDetailsScreen extends ConsumerWidget {
  const EmployeeDetailsScreen({super.key, required this.employeeId});
  final String employeeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emp = ref.watch(appStateProvider).employees.where((e) => e.id == employeeId).firstOrNull;
    if (emp == null) return Scaffold(appBar: AppBar(), body: const MuallimEmptyState(icon: Icons.person_off_outlined, title: 'Employee not found', message: 'The selected employee record is unavailable.'));
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: Text(emp.name),
          actions: [
            IconButton(onPressed: () => context.push('${AppRoutes.system}/employees/add?id=${emp.id}'), icon: const Icon(Icons.edit_outlined)),
            IconButton(onPressed: () async { final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(title: const Text('Delete Employee'), content: const Text('Delete this employee record?'), actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: const Text('Cancel')), TextButton(onPressed: ()=>Navigator.pop(context,true), child: const Text('Delete', style: TextStyle(color: AppColors.error)))])); if (ok == true) { ref.read(appStateProvider.notifier).deleteEmployee(emp.id); if (context.mounted) context.pop(); } }, icon: const Icon(Icons.delete_outline, color: AppColors.error)),
          ],
          bottom: const TabBar(isScrollable: true, tabs: [Tab(text:'Overview'),Tab(text:'Salary'),Tab(text:'Attendance'),Tab(text:'Leave'),Tab(text:'Documents'),Tab(text:'Payments')]),
        ),
        body: TabBarView(children: [
          _overview(emp),
          _salary(emp),
          _simpleList('Attendance', ['Present - 22 days', 'Late - 2 days', 'Absent - 1 day']),
          _simpleList('Leave', ['Annual Leave - 2 days approved', 'Sick Leave - 1 day pending']),
          _simpleList('Documents', ['Employment Contract.pdf', 'ID Copy.jpg', 'Bank Details.pdf']),
          _simpleList('Payment History', ['October 2026 - ${AppFormatters.currency(emp.netSalary)} - Paid', 'September 2026 - ${AppFormatters.currency(emp.netSalary)} - Paid']),
        ]),
      ),
    );
  }

  Widget _overview(dynamic emp) => ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [MuallimCard(child: Column(children: [CircleAvatar(radius: 36, backgroundColor: AppColors.primaryGold.withValues(alpha: 0.15), child: Text(emp.name.split(' ').map((p)=>p[0]).take(2).join(), style: const TextStyle(color: AppColors.primaryGold, fontSize: 22, fontWeight: FontWeight.w700))), const SizedBox(height: 12), Text(emp.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)), Text('${emp.designation} • ${emp.department}', style: const TextStyle(color: AppColors.mutedText)), const SizedBox(height: 8), MuallimStatusBadge(label: emp.status)])), const SizedBox(height: 16), MuallimCard(child: Column(children: [_row('Employee ID', emp.employeeId), _row('Email', emp.email), _row('Phone', emp.phone), _row('Address', emp.address), _row('Joining Date', AppFormatters.date(emp.joiningDate)), _row('Payment Method', emp.paymentMethod)]))]);
  Widget _salary(dynamic emp) => ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [MuallimCard(child: Column(children: [_row('Base Salary', AppFormatters.currency(emp.baseSalary)), _row('Allowances', AppFormatters.currency(emp.allowances)), _row('Deductions', AppFormatters.currency(emp.deductions)), const Divider(height: 24), _row('Net Salary', AppFormatters.currency(emp.netSalary))]))]);
  Widget _simpleList(String title, List<String> items) => ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)), const SizedBox(height: 12), ...items.map((e) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [const Icon(Icons.check_circle_outline, color: AppColors.primaryGold, size: 18), const SizedBox(width: 10), Expanded(child: Text(e))])))]))]);
  Widget _row(String l, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [Expanded(child: Text(l, style: const TextStyle(color: AppColors.mutedText))), Expanded(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w500)))]));
}

