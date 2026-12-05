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

class EmployeeListScreen extends ConsumerStatefulWidget {
  const EmployeeListScreen({super.key});
  @override
  ConsumerState<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends ConsumerState<EmployeeListScreen> {
  String _query = '';
  String _status = 'All';
  @override
  Widget build(BuildContext context) {
    final employees = ref.watch(appStateProvider).employees.where((e) {
      final q = _query.toLowerCase();
      return (e.name.toLowerCase().contains(q) || e.employeeId.toLowerCase().contains(q) || e.designation.toLowerCase().contains(q)) && (_status == 'All' || e.status == _status);
    }).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Employees'), actions: [IconButton(onPressed: () => context.push('${AppRoutes.system}/employees/add'), icon: const Icon(Icons.add))]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(AppSpacing.screenPadding), child: Column(children: [
          TextField(decoration: const InputDecoration(hintText: 'Search employees', prefixIcon: Icon(Icons.search)), onChanged: (v) => setState(() => _query = v)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(initialValue: _status, decoration: const InputDecoration(labelText: 'Status'), items: const ['All', 'Active', 'On Leave', 'Inactive'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => _status = v ?? 'All')),
        ])),
        Expanded(child: employees.isEmpty ? const MuallimEmptyState(icon: Icons.people_outline, title: 'No employees', message: 'Add employees to manage payroll and records.') : ListView.separated(padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding,0,AppSpacing.screenPadding,24), itemCount: employees.length, separatorBuilder: (_, _)=>const SizedBox(height: 10), itemBuilder: (_, i) {
          final e = employees[i];
          return MuallimCard(onTap: () => context.push('${AppRoutes.system}/employees/${e.id}'), padding: const EdgeInsets.all(14), child: Row(children: [
            CircleAvatar(radius: 24, backgroundColor: AppColors.primaryGold.withValues(alpha: 0.15), child: Text(e.name.split(' ').map((p)=>p[0]).take(2).join(), style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.w700))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e.name, style: const TextStyle(fontWeight: FontWeight.w600)), Text('${e.employeeId} • ${e.designation}', style: const TextStyle(color: AppColors.mutedText, fontSize: 12)), const SizedBox(height: 4), Text(AppFormatters.currency(e.baseSalary), style: const TextStyle(color: AppColors.secondaryText, fontSize: 12))])),
            MuallimStatusBadge(label: e.status),
          ]));
        })),
      ]),
    );
  }
}

