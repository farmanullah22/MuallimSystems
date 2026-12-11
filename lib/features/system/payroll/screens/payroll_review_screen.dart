import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../data/services/payroll_pdf_service.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';
import '../../../../shared/widgets/muallim_states.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';
import '../../payroll/payroll_providers.dart';

class PayrollReviewScreen extends ConsumerStatefulWidget {
  const PayrollReviewScreen({super.key});

  @override
  ConsumerState<PayrollReviewScreen> createState() => _PayrollReviewScreenState();
}

class _ReviewEntry {
  _ReviewEntry({
    required this.id,
    this.employee,
    required this.name,
    required this.code,
    required this.base,
    required this.allowances,
    required this.bonuses,
    required this.overtime,
    required this.deductions,
    required this.advances,
    required this.otherAdjustments,
    this.notes = '',
    this.uncertain = false,
    this.rawText = '',
  });

  final String id;
  Employee? employee;
  String name;
  String code;
  double base;
  double allowances;
  double bonuses;
  double overtime;
  double deductions;
  double advances;
  double otherAdjustments;
  String notes;
  bool uncertain;
  bool include = true;
  String rawText;

  double get net =>
      base + allowances + bonuses + overtime - deductions - advances + otherAdjustments;
}

class _PayrollReviewScreenState extends ConsumerState<PayrollReviewScreen> {
  final _uuid = const Uuid();
  final _entries = <_ReviewEntry>[];
  late String _draftId;
  PayrollExtraction? _extraction;
  String _period = '';
  DateTime _periodStart = DateTime.now();
  DateTime _periodEnd = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _draftId = _uuid.v4();
    _load();
  }

  void _load() {
    final extraction = ref.read(extractedPayrollProvider);
    if (extraction == null) return;
    _extraction = extraction;
    _period = extraction.periodLabel;
    _periodStart = extraction.periodStart;
    _periodEnd = extraction.periodEnd;
    final employees = ref.read(appStateProvider).employees;
    for (final row in extraction.rows) {
      Employee? employee;
      if (row.employeeRecordId != null) {
        employee = employees.where((e) => e.id == row.employeeRecordId).firstOrNull;
      }
      employee ??= employees
          .where(
            (e) =>
                e.employeeId.toLowerCase() == row.employeeId.toLowerCase() ||
                e.name.toLowerCase() == row.employeeName.toLowerCase(),
          )
          .firstOrNull;
      _entries.add(
        _ReviewEntry(
          id: _uuid.v4(),
          employee: employee,
          name: employee?.name ?? row.employeeName,
          code: employee?.employeeId ?? row.employeeId,
          base: row.baseSalary,
          allowances: row.allowances,
          bonuses: row.bonuses,
          overtime: row.overtime,
          deductions: row.deductions,
          advances: row.advances,
          otherAdjustments: 0,
          notes: row.notes,
          uncertain: row.uncertain || employee == null,
          rawText: row.rawText,
        ),
      );
    }
  }

  List<_ReviewEntry> get _included => _entries.where((e) => e.include).toList();

  double get _gross => _included.fold(
        0,
        (sum, e) => sum + e.base + e.allowances + e.bonuses + e.overtime,
      );
  double get _deductions => _included.fold(
        0,
        (sum, e) => sum + e.deductions + e.advances - e.otherAdjustments,
      );
  double get _net => _included.fold(0, (sum, e) => sum + e.net);

  String? _validationError() {
    if (_included.isEmpty) return 'Include at least one employee row.';
    final seen = <String>{};
    for (final entry in _included) {
      final employee = entry.employee;
      if (employee == null) {
        return 'Match every included row to an employee, or uncheck it.';
      }
      if (!seen.add(employee.id)) {
        return '${employee.name} appears more than once. Remove the duplicate row.';
      }
      if (entry.base <= 0) {
        return 'Base salary must be greater than zero for ${employee.name}.';
      }
      if (entry.base < 0 ||
          entry.allowances < 0 ||
          entry.bonuses < 0 ||
          entry.overtime < 0 ||
          entry.deductions < 0 ||
          entry.advances < 0) {
        return 'Negative amounts are not allowed for ${employee.name}.';
      }
      if (entry.net <= 0) {
        return 'Net salary must be greater than zero for ${employee.name}.';
      }
    }
    if (_periodEnd.isBefore(_periodStart)) {
      return 'The payroll end date cannot be before the start date.';
    }
    return null;
  }

  List<PayrollItem> _items() => _included
      .map(
        (entry) => PayrollItem(
          id: entry.id,
          employeeId: entry.employee!.id,
          employeeCode: entry.employee!.employeeId,
          employeeName: entry.employee!.name,
          baseSalary: entry.base,
          allowances: entry.allowances,
          bonuses: entry.bonuses,
          overtime: entry.overtime,
          deductions: entry.deductions,
          advances: entry.advances,
          otherAdjustments: entry.otherAdjustments,
          notes: entry.notes,
        ),
      )
      .toList();

  PayrollRecord _record({required String status}) {
    return PayrollRecord(
      id: _draftId,
      period: _period,
      periodStart: _periodStart,
      periodEnd: _periodEnd,
      date: DateTime.now(),
      status: status,
      totalEmployees: _items().length,
      grossSalary: _gross,
      totalDeductions: _deductions,
      totalBonuses: _included.fold(0, (s, e) => s + e.bonuses),
      totalOvertime: _included.fold(0, (s, e) => s + e.overtime),
      totalAdvances: _included.fold(0, (s, e) => s + e.advances),
      netPayroll: _net,
      paidAmount: 0,
      sourceDocumentId: ref.read(pendingPayrollFileProvider)?.documentId,
      baseCurrency: ref.read(appStateProvider).settings.baseCurrency,
      exchangeRate: 1,
      notes: _extraction == null
          ? ''
          : 'Extracted from ${_extraction!.fileName}. Every amount was reviewed before approval.',
      items: _items(),
    );
  }

  Future<void> _saveDraft() async {
    final error = _validationError();
    if (error != null) {
      _showError(error);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(appStateProvider.notifier).savePayrollDraft(_record(status: 'Draft'));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payroll draft saved.')),
      );
    } catch (error) {
      if (mounted) _showError(error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _approve() async {
    final error = _validationError();
    if (error != null) {
      _showError(error);
      return;
    }
    final currency = ref.read(appStateProvider).settings.baseCurrency;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve payroll?'),
        content: Text(
          'This will create a permanent payroll record for ${_items().length} '
          'employee(s):\n\nGross ${AppFormatters.currency(_gross, currency: currency)}\n'
          'Deductions ${AppFormatters.currency(_deductions, currency: currency)}\n'
          'Net ${AppFormatters.currency(_net, currency: currency)}\n\n'
          'Approved payroll cannot be edited. Payments are recorded separately.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(appStateProvider.notifier).approvePayroll(_record(status: 'Approved'));
      if (!mounted) return;
      ref.read(extractedPayrollProvider.notifier).state = null;
      ref.read(pendingPayrollFileProvider.notifier).state = null;
      context.go('${AppRoutes.system}/payroll/$_draftId');
    } catch (error) {
      if (mounted) _showError(error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickPeriodDate({required bool start}) async {
    final initial = start ? _periodStart : _periodEnd;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _periodStart = picked;
        if (_periodEnd.isBefore(_periodStart)) _periodEnd = _periodStart;
      } else {
        _periodEnd = picked;
        if (_periodEnd.isBefore(_periodStart)) _periodStart = _periodEnd;
      }
      _period =
          '${AppFormatters.monthYear(_periodStart)}${_periodStart.month == _periodEnd.month && _periodStart.year == _periodEnd.year ? '' : ' – ${AppFormatters.monthYear(_periodEnd)}'}';
    });
  }

  Future<void> _addManualRow() async {
    final employees = ref.read(appStateProvider).employees;
    if (employees.isEmpty) {
      _showError('Add employees before creating payroll rows.');
      return;
    }
    final used = _included.map((e) => e.employee?.id).whereType<String>().toSet();
    final available = employees.where((e) => !used.contains(e.id)).toList();
    if (available.isEmpty) {
      _showError('Every employee is already on this payroll.');
      return;
    }
    final selected = await showDialog<Employee>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Add employee row'),
        children: [
          for (final employee in available)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(employee),
              child: Text('${employee.name}  ·  ${employee.employeeId}'),
            ),
        ],
      ),
    );
    if (selected == null) return;
    setState(() {
      _entries.add(
        _ReviewEntry(
          id: _uuid.v4(),
          employee: selected,
          name: selected.name,
          code: selected.employeeId,
          base: selected.baseSalary,
          allowances: selected.allowances,
          bonuses: 0,
          overtime: 0,
          deductions: selected.deductions,
          advances: 0,
          otherAdjustments: 0,
          uncertain: false,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final currency = state.settings.baseCurrency;
    if (_extraction == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Payroll Review')),
        body: MuallimEmptyState(
          icon: Icons.upload_file_outlined,
          title: 'No extracted payroll',
          message: 'Upload a payroll PDF to create an editable review.',
          actionLabel: 'Upload payroll PDF',
          onAction: () => context.go('${AppRoutes.system}/payroll/generate'),
        ),
      );
    }
    final issue = _validationError();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payroll Review'),
        actions: [
          IconButton(
            tooltip: 'Add employee row',
            onPressed: _saving ? null : _addManualRow,
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MuallimGoldButton(
                label: 'Approve Payroll',
                onPressed: _saving || issue != null ? null : _approve,
                isLoading: _saving,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving || issue != null ? null : _saveDraft,
                      child: const Text('Save Draft'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () {
                              ref.read(extractedPayrollProvider.notifier).state = null;
                              context.go('${AppRoutes.system}/payroll/generate');
                            },
                      child: const Text('Discard'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.description_outlined, color: AppColors.primaryGold),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _extraction!.fileName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${_extraction!.rows.length} row(s) extracted',
                            style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  initialValue: _period,
                  decoration: const InputDecoration(labelText: 'Payroll period'),
                  onChanged: (value) => setState(() => _period = value),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _dateTile('Period start', _periodStart, () => _pickPeriodDate(start: true))),
                    const SizedBox(width: 10),
                    Expanded(child: _dateTile('Period end', _periodEnd, () => _pickPeriodDate(start: false))),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    _summary('Employees', '${_included.length}'),
                    _summary('Gross', AppFormatters.currency(_gross, currency: currency)),
                    _summary('Deductions', AppFormatters.currency(_deductions, currency: currency)),
                    _summary('Net', AppFormatters.currency(_net, currency: currency)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (issue != null)
            MuallimCard(
              borderColor: AppColors.warning.withValues(alpha: 0.5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: AppColors.warning),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      issue,
                      style: const TextStyle(color: AppColors.secondaryText, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          ..._entries.map((entry) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _entryCard(entry, state.employees, currency),
              )),
          const SizedBox(height: 90),
        ],
      ),
    );
  }

  Widget _dateTile(String label, DateTime date, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Text(AppFormatters.date(date)),
      ),
    );
  }

  Widget _summary(String label, String value) {
    return Text(
      '$label: $value',
      style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
    );
  }

  Widget _entryCard(_ReviewEntry entry, List<Employee> employees, String currency) {
    final matched = entry.employee != null;
    return MuallimCard(
      borderColor: !entry.include
          ? null
          : !matched
              ? AppColors.error.withValues(alpha: 0.5)
              : entry.uncertain
                  ? AppColors.warning.withValues(alpha: 0.5)
                  : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: entry.include,
                onChanged: (value) => setState(() => entry.include = value ?? true),
              ),
              Expanded(
                child: Text(
                  entry.employee?.name ?? entry.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              MuallimStatusBadge(
                label: !entry.include
                    ? 'Skipped'
                    : !matched
                        ? 'Unmatched'
                        : entry.uncertain
                            ? 'Needs Review'
                            : 'Matched',
              ),
              IconButton(
                tooltip: 'Remove row',
                onPressed: () => setState(() => _entries.remove(entry)),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Extracted ID: ${entry.code.isEmpty ? '—' : entry.code}',
            style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: entry.employee?.id,
            decoration: const InputDecoration(labelText: 'Employee'),
            hint: const Text('Match an employee'),
            items: employees
                .map(
                  (e) => DropdownMenuItem(
                    value: e.id,
                    child: Text('${e.name} (${e.employeeId})', overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (id) {
              if (id == null) return;
              final employee = employees.where((e) => e.id == id).firstOrNull;
              if (employee == null) return;
              setState(() {
                entry.employee = employee;
                entry.name = employee.name;
                entry.code = employee.employeeId;
                entry.uncertain = false;
              });
            },
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 700 ? 4 : 2;
              const spacing = 10.0;
              final width =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              final fields = [
                _numField('Base', entry.base, (v) => entry.base = v),
                _numField('Allowances', entry.allowances, (v) => entry.allowances = v),
                _numField('Bonuses', entry.bonuses, (v) => entry.bonuses = v),
                _numField('Overtime', entry.overtime, (v) => entry.overtime = v),
                _numField('Deductions', entry.deductions, (v) => entry.deductions = v),
                _numField('Advances', entry.advances, (v) => entry.advances = v),
                _numField('Adjustments', entry.otherAdjustments, (v) => entry.otherAdjustments = v),
              ];
              return Wrap(
                spacing: spacing,
                runSpacing: 10,
                children: [
                  for (final field in fields) SizedBox(width: width, child: field),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Net: ${AppFormatters.currency(entry.net, currency: currency)}',
              style: const TextStyle(
                color: AppColors.primaryGold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (entry.uncertain && entry.employee != null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'The extracted figures were ambiguous. Verify every amount before approval.',
                style: TextStyle(color: AppColors.warning, fontSize: 11.5),
              ),
            ),
          if (entry.rawText.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              title: const Text(
                'Extracted text',
                style: TextStyle(fontSize: 12, color: AppColors.mutedText),
              ),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: SelectableText(
                    entry.rawText,
                    style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _numField(String label, double value, ValueChanged<double> onChanged) {
    return TextFormField(
      initialValue: value == 0 ? '0' : value.toStringAsFixed(2),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
      onChanged: (text) {
        setState(() => onChanged(double.tryParse(text.replaceAll(',', '')) ?? 0));
      },
    );
  }
}
