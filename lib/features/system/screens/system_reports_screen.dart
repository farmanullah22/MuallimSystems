import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../data/services/export_service.dart';
import '../../../data/services/financial_calculator.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';

enum _ReportPeriod { thisMonth, lastMonth, thisQuarter, thisYear, allTime }

extension _ReportPeriodInfo on _ReportPeriod {
  String get label => switch (this) {
        _ReportPeriod.thisMonth => 'This month',
        _ReportPeriod.lastMonth => 'Last month',
        _ReportPeriod.thisQuarter => 'This quarter',
        _ReportPeriod.thisYear => 'This year',
        _ReportPeriod.allTime => 'All time',
      };

  DateTimeRange? range(DateTime now) {
    return switch (this) {
      _ReportPeriod.thisMonth => DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 0),
        ),
      _ReportPeriod.lastMonth => DateTimeRange(
          start: DateTime(now.year, now.month - 1, 1),
          end: DateTime(now.year, now.month, 0),
        ),
      _ReportPeriod.thisQuarter => DateTimeRange(
          start: DateTime(now.year, ((now.month - 1) ~/ 3) * 3 + 1, 1),
          end: DateTime(now.year, ((now.month - 1) ~/ 3) * 3 + 4, 0),
        ),
      _ReportPeriod.thisYear => DateTimeRange(
          start: DateTime(now.year, 1, 1),
          end: DateTime(now.year, 12, 31),
        ),
      _ReportPeriod.allTime => null,
    };
  }
}

class SystemReportsScreen extends ConsumerStatefulWidget {
  const SystemReportsScreen({super.key});

  @override
  ConsumerState<SystemReportsScreen> createState() => _SystemReportsScreenState();
}

class _SystemReportsScreenState extends ConsumerState<SystemReportsScreen> {
  _ReportPeriod _period = _ReportPeriod.thisMonth;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final base = state.settings.baseCurrency;
    final now = DateTime.now();
    final range = _period.range(now);

    final transactions = state.companyTransactions
        .where((transaction) => _within(transaction.date, range))
        .toList();
    var income = 0.0;
    var expenses = 0.0;
    for (final transaction in transactions) {
      final value = FinancialCalculator.transaction(state, transaction);
      if (transaction.type == TransactionType.income) {
        income += value;
      } else {
        expenses += value;
      }
    }
    final net = income - expenses;

    final payrolls = state.payrollRecords
        .where((record) => _within(record.date, range))
        .toList();
    var payrollNet = 0.0;
    var payrollPaid = 0.0;
    for (final record in payrolls) {
      final netBase = FinancialCalculator.payroll(state, record);
      payrollNet += netBase;
      if (record.netPayroll != 0) {
        payrollPaid += netBase *
            (record.paidAmount / record.netPayroll).clamp(0.0, 1.0);
      }
    }
    final payrollPending = payrollNet - payrollPaid;

    final employees = state.employees;
    final active = employees.where((employee) => employee.status == 'Active').length;
    final onLeave = employees.where((employee) => employee.status == 'On Leave').length;
    final inactive = employees.where((employee) => employee.status == 'Inactive').length;
    final joined = employees
        .where((employee) => _within(employee.joiningDate, range))
        .length;

    final attendance = state.attendance
        .where((record) => _within(record.date, range))
        .toList();
    var present = 0;
    var late = 0;
    var absent = 0;
    var halfDay = 0;
    var attendanceLeave = 0;
    for (final record in attendance) {
      switch (record.status) {
        case AttendanceStatus.present:
          present++;
        case AttendanceStatus.late:
          late++;
        case AttendanceStatus.absent:
          absent++;
        case AttendanceStatus.halfDay:
          halfDay++;
        case AttendanceStatus.leave:
          attendanceLeave++;
      }
    }

    final leaves = state.leaveRequests
        .where((request) => _within(request.startDate, range))
        .toList();
    final pendingLeave =
        leaves.where((request) => request.status == LeaveStatus.pending).length;
    final approvedLeave =
        leaves.where((request) => request.status == LeaveStatus.approved).length;
    final rejectedLeave =
        leaves.where((request) => request.status == LeaveStatus.rejected).length;

    String money(double value) => AppFormatters.currency(value, currency: base);
    String count(int value) => AppFormatters.number(value);

    final sections = <(String, List<(String, String)>)>[
      ('Company finance', [
        ('Income', money(income)),
        ('Expenses', money(expenses)),
        ('Net position', money(net)),
        ('Transactions', count(transactions.length)),
      ]),
      ('Payroll', [
        ('Payroll runs', count(payrolls.length)),
        ('Net payroll', money(payrollNet)),
        ('Paid', money(payrollPaid)),
        ('Outstanding', money(payrollPending)),
      ]),
      ('Employees', [
        ('Total employees', count(employees.length)),
        ('Active', count(active)),
        ('On leave', count(onLeave)),
        ('Inactive', count(inactive)),
        ('Joined this period', count(joined)),
      ]),
      ('Attendance', [
        ('Present', count(present)),
        ('Late', count(late)),
        ('Absent', count(absent)),
        ('Half day', count(halfDay)),
        ('Leave', count(attendanceLeave)),
        ('Records', count(attendance.length)),
      ]),
      ('Leave', [
        ('Pending', count(pendingLeave)),
        ('Approved', count(approvedLeave)),
        ('Rejected', count(rejectedLeave)),
        ('Requests', count(leaves.length)),
      ]),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('System Reports')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          DropdownButtonFormField<_ReportPeriod>(
            initialValue: _period,
            decoration: const InputDecoration(labelText: 'Period'),
            items: _ReportPeriod.values
                .map((period) =>
                    DropdownMenuItem(value: period, child: Text(period.label)))
                .toList(),
            onChanged: (value) =>
                setState(() => _period = value ?? _ReportPeriod.thisMonth),
          ),
          const SizedBox(height: 6),
          Text(
            range == null
                ? 'All recorded company history • base currency $base'
                : '${AppFormatters.date(range.start)} – ${AppFormatters.date(range.end)} • base currency $base',
            style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
          ),
          const SizedBox(height: 16),
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MuallimSectionHeader(title: 'Company Income & Expenses'),
                const SizedBox(height: 10),
                _row('Income', money(income), color: AppColors.success),
                _row('Expenses', money(expenses), color: AppColors.error),
                const Divider(height: 20, color: AppColors.borderSoft),
                _row(
                  'Net position',
                  money(net),
                  color: net < 0 ? AppColors.error : AppColors.primaryGold,
                  strong: true,
                ),
                _row('Transactions', count(transactions.length)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MuallimSectionHeader(title: 'Payroll'),
                const SizedBox(height: 10),
                _row('Payroll runs', count(payrolls.length)),
                _row('Net payroll', money(payrollNet)),
                _row('Paid', money(payrollPaid), color: AppColors.success),
                _row('Outstanding', money(payrollPending), color: AppColors.warning),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MuallimSectionHeader(title: 'Workforce'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _metric('Total', count(employees.length), AppColors.info)),
                    Expanded(child: _metric('Active', count(active), AppColors.success)),
                    Expanded(child: _metric('On leave', count(onLeave), AppColors.warning)),
                    Expanded(child: _metric('Inactive', count(inactive), AppColors.mutedText)),
                  ],
                ),
                const Divider(height: 22, color: AppColors.borderSoft),
                _row('Joined this period', count(joined)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MuallimSectionHeader(title: 'Attendance'),
                const SizedBox(height: 10),
                _row('Present', count(present), color: AppColors.success),
                _row('Late', count(late), color: AppColors.warning),
                _row('Absent', count(absent), color: AppColors.error),
                _row('Half day', count(halfDay), color: AppColors.info),
                _row('Leave', count(attendanceLeave), color: AppColors.warning),
                const Divider(height: 20, color: AppColors.borderSoft),
                _row('Records', count(attendance.length)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MuallimSectionHeader(title: 'Leave'),
                const SizedBox(height: 10),
                _row('Pending', count(pendingLeave), color: AppColors.warning),
                _row('Approved', count(approvedLeave), color: AppColors.success),
                _row('Rejected', count(rejectedLeave), color: AppColors.error),
                const Divider(height: 20, color: AppColors.borderSoft),
                _row('Requests', count(leaves.length)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _exportPdf(
                    state,
                    'System Report • ${_period.label}',
                    sections,
                  ),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Export PDF'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _exportExcel(state),
                  icon: const Icon(Icons.table_chart_outlined),
                  label: const Text('Export Excel'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  bool _within(DateTime date, DateTimeRange? range) {
    if (range == null) return true;
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(range.start.year, range.start.month, range.start.day);
    final end = DateTime(range.end.year, range.end.month, range.end.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  Future<void> _exportPdf(
    AppState state,
    String title,
    List<(String, List<(String, String)>)> sections,
  ) async {
    try {
      await ExportService.exportReportPdf(
        context,
        state,
        title: title,
        sections: sections,
      );
    } catch (error) {
      _showMessage('Could not export the PDF: $error');
    }
  }

  Future<void> _exportExcel(AppState state) async {
    try {
      await ExportService.exportAllExcel(context, state);
    } catch (error) {
      _showMessage('Could not export the Excel workbook: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _metric(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 17),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {Color? color, bool strong = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 12.5),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color ?? AppColors.primaryText,
              fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
              fontSize: strong ? 16 : 13,
            ),
          ),
        ],
      ),
    );
  }
}
