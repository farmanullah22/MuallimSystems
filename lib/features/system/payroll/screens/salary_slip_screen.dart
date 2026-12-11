import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/file_saver.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../data/services/payroll_slip_service.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';
import '../../../../shared/widgets/muallim_states.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';

class SalarySlipScreen extends ConsumerStatefulWidget {
  const SalarySlipScreen({
    super.key,
    required this.payrollId,
    required this.employeeId,
  });

  final String payrollId;
  final String employeeId;

  @override
  ConsumerState<SalarySlipScreen> createState() => _SalarySlipScreenState();
}

class _SalarySlipScreenState extends ConsumerState<SalarySlipScreen> {
  bool _working = false;

  String _fileName(PayrollRecord payroll, PayrollItem item) {
    final name = item.employeeName.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_');
    return 'salary_slip_${name}_${payroll.period.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')}.pdf';
  }

  Future<void> _save(PayrollRecord payroll, PayrollItem item) async {
    setState(() => _working = true);
    try {
      final state = ref.read(appStateProvider);
      final bytes = await PayrollSlipService.build(
        state: state,
        payroll: payroll,
        item: item,
      );
      final saved = await saveBytesToDevice(
        fileName: _fileName(payroll, item),
        bytes: bytes,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(saved ? 'Salary slip saved.' : 'Save cancelled.')),
        );
      }
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _share(PayrollRecord payroll, PayrollItem item) async {
    setState(() => _working = true);
    try {
      final state = ref.read(appStateProvider);
      final bytes = await PayrollSlipService.build(
        state: state,
        payroll: payroll,
        item: item,
      );
      await Printing.sharePdf(bytes: bytes, filename: _fileName(payroll, item));
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _print(PayrollRecord payroll, PayrollItem item) async {
    setState(() => _working = true);
    try {
      final state = ref.read(appStateProvider);
      final bytes = await PayrollSlipService.build(
        state: state,
        payroll: payroll,
        item: item,
      );
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Salary slip failed: $error')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final payroll = state.payrollRecords
        .where((r) => r.id == widget.payrollId)
        .firstOrNull;
    final item = payroll?.items
        .where((i) => i.employeeId == widget.employeeId)
        .firstOrNull;
    if (payroll == null || item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Salary Slip')),
        body: const MuallimEmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Salary slip not found',
          message: 'The payroll run or employee line no longer exists.',
        ),
      );
    }
    final employee = state.employees
        .where((e) => e.id == item.employeeId)
        .firstOrNull;
    final currency = payroll.baseCurrency;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Salary Slip'),
        actions: [
          IconButton(
            tooltip: 'Print',
            onPressed: _working ? null : () => _print(payroll, item),
            icon: const Icon(Icons.print_outlined),
          ),
          IconButton(
            tooltip: 'Save PDF',
            onPressed: _working ? null : () => _save(payroll, item),
            icon: const Icon(Icons.download_outlined),
          ),
        ],
      ),
      body: FutureBuilder<Uint8List>(
        future: PayrollSlipService.build(state: state, payroll: payroll, item: item),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                child: Text(
                  'The salary slip could not be generated: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              MuallimCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        state.settings.businessName.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.primaryGold,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    Center(
                      child: Text(
                        state.settings.tagline,
                        style: const TextStyle(color: AppColors.mutedText),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'SALARY SLIP',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        MuallimStatusBadge(label: payroll.status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      payroll.period,
                      style: const TextStyle(color: AppColors.mutedText),
                    ),
                    const Divider(height: 28),
                    _row('Employee', item.employeeName),
                    _row('Employee ID', item.employeeCode),
                    _row('Designation', employee?.designation ?? '—'),
                    _row(
                      'Payroll Period',
                      '${AppFormatters.date(payroll.periodStart)} – ${AppFormatters.date(payroll.periodEnd)}',
                    ),
                    _row('Payment Method', employee?.paymentMethod ?? '—'),
                    _row(
                      'Approved',
                      payroll.approvedAt == null
                          ? 'Pending'
                          : '${AppFormatters.date(payroll.approvedAt!)}${payroll.approvedBy == null ? '' : ' by ${payroll.approvedBy}'}',
                    ),
                    const Divider(height: 28),
                    const Text('Earnings', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _row('Base Salary', AppFormatters.currency(item.baseSalary, currency: currency)),
                    _row('Allowances', AppFormatters.currency(item.allowances, currency: currency)),
                    _row('Bonuses', AppFormatters.currency(item.bonuses, currency: currency)),
                    _row('Overtime', AppFormatters.currency(item.overtime, currency: currency)),
                    const Divider(height: 28),
                    const Text('Deductions', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _row('Deductions', AppFormatters.currency(item.deductions, currency: currency)),
                    _row('Advances', AppFormatters.currency(item.advances, currency: currency)),
                    if (item.otherAdjustments != 0)
                      _row(
                        'Other Adjustments',
                        AppFormatters.currency(item.otherAdjustments, currency: currency),
                      ),
                    const Divider(height: 28),
                    _row('Net Salary', AppFormatters.currency(item.netSalary, currency: currency), highlight: true),
                    _row('Paid', AppFormatters.currency(item.paidAmount, currency: currency)),
                    _row(
                      'Balance',
                      AppFormatters.currency(item.netSalary - item.paidAmount, currency: currency),
                      highlight: (item.netSalary - item.paidAmount).abs() > 0.005,
                    ),
                    if (item.notes.trim().isNotEmpty) ...[
                      const Divider(height: 28),
                      const Text('Notes', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(
                        item.notes,
                        style: const TextStyle(color: AppColors.secondaryText, height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: CircularProgressIndicator())
              else if (snapshot.hasData)
                MuallimCard(
                  padding: const EdgeInsets.all(8),
                  child: SizedBox(
                    height: 620,
                    child: PdfPreview(
                      build: (_) async => snapshot.data!,
                      pdfFileName: _fileName(payroll, item),
                      canChangePageFormat: false,
                      canChangeOrientation: false,
                      canDebug: false,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              MuallimGoldButton(
                label: 'Save PDF',
                isLoading: _working,
                onPressed: () => _save(payroll, item),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _working ? null : () => _share(payroll, item),
                icon: const Icon(Icons.share_outlined),
                label: const Text('Share PDF'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _row(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: highlight ? AppColors.primaryText : AppColors.mutedText,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: highlight ? AppColors.primaryGold : AppColors.primaryText,
                fontSize: highlight ? 18 : 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
