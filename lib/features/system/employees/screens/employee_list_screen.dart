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
    final state = ref.watch(appStateProvider);
    final base = state.settings.baseCurrency;
    final employees = state.employees;
    final statuses = <String>{'All', ...employees.map((employee) => employee.status)};
    final selectedStatus = statuses.contains(_status) ? _status : 'All';

    final filtered = employees.where((employee) {
      final query = _query.trim().toLowerCase();
      final matchesQuery = query.isEmpty ||
          employee.name.toLowerCase().contains(query) ||
          employee.employeeId.toLowerCase().contains(query) ||
          employee.designation.toLowerCase().contains(query) ||
          employee.department.toLowerCase().contains(query);
      final matchesStatus = selectedStatus == 'All' || employee.status == selectedStatus;
      return matchesQuery && matchesStatus;
    }).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final active = employees.where((employee) => employee.status == 'Active').length;
    final onLeave = employees.where((employee) => employee.status == 'On Leave').length;
    final inactive = employees.where((employee) => employee.status == 'Inactive').length;
    final monthlyPayroll = employees
        .where((employee) => employee.status.toLowerCase() != 'inactive')
        .fold(0.0, (sum, employee) => sum + employee.netSalary);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Employees'),
        actions: [
          IconButton(
            tooltip: 'Add employee',
            onPressed: () => context.push('${AppRoutes.system}/employees/add'),
            icon: const Icon(Icons.add),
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
              0,
            ),
            child: MuallimCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _metric('Total', '${employees.length}', AppColors.info),
                      ),
                      Expanded(
                        child: _metric('Active', '$active', AppColors.success),
                      ),
                      Expanded(
                        child: _metric('On leave', '$onLeave', AppColors.warning),
                      ),
                      Expanded(
                        child: _metric('Inactive', '$inactive', AppColors.mutedText),
                      ),
                    ],
                  ),
                  const Divider(height: 24, color: AppColors.borderSoft),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Monthly payroll',
                          style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                        ),
                      ),
                      Text(
                        AppFormatters.currency(monthlyPayroll, currency: base),
                        style: const TextStyle(
                          color: AppColors.primaryGold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Salaries are recorded in the base currency ($base).',
                      style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.md,
              AppSpacing.screenPadding,
              AppSpacing.sm,
            ),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search employees',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: selectedStatus,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: statuses
                      .map((status) =>
                          DropdownMenuItem(value: status, child: Text(status)))
                      .toList(),
                  onChanged: (value) => setState(() => _status = value ?? 'All'),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? MuallimEmptyState(
                    icon: Icons.people_outline,
                    title: employees.isEmpty ? 'No employees yet' : 'No matching employees',
                    message: employees.isEmpty
                        ? 'Add your team to manage payroll, attendance, leave and documents.'
                        : 'Try a different search or status filter.',
                    actionLabel: employees.isEmpty ? 'Add employee' : null,
                    onAction: employees.isEmpty
                        ? () => context.push('${AppRoutes.system}/employees/add')
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      0,
                      AppSpacing.screenPadding,
                      24,
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final employee = filtered[index];
                      return MuallimCard(
                        onTap: () =>
                            context.push('${AppRoutes.system}/employees/${employee.id}'),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: AppColors.primaryGold.withValues(alpha: 0.15),
                              child: Text(
                                _initials(employee.name),
                                style: const TextStyle(
                                  color: AppColors.primaryGold,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    employee.name,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    '${employee.employeeId} • ${employee.designation}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.mutedText,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    AppFormatters.currency(
                                      employee.netSalary,
                                      currency: base,
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            MuallimStatusBadge(label: employee.status),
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

  Widget _metric(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 17),
        ),
      ],
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'.toUpperCase();
  }
}
