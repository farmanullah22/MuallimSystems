import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../data/services/document_service.dart';
import '../../../../data/services/export_service.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';
import '../../../../shared/widgets/muallim_section_header.dart';
import '../../../../shared/widgets/muallim_states.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';

class PayrollDetailsScreen extends ConsumerStatefulWidget {
  const PayrollDetailsScreen({super.key, required this.payrollId});

  final String payrollId;

  @override
  ConsumerState<PayrollDetailsScreen> createState() => _PayrollDetailsScreenState();
}

class _PayrollDetailsScreenState extends ConsumerState<PayrollDetailsScreen> {
  bool _working = false;

  Future<void> _recordPayment(PayrollRecord record) async {
    final controller = TextEditingController(
      text: record.pendingAmount.toStringAsFixed(2),
    );
    final amount = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Record payroll payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Outstanding: ${AppFormatters.currency(record.pendingAmount, currency: record.baseCurrency)}',
              style: const TextStyle(color: AppColors.mutedText),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Payment amount'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(controller.text.trim().replaceAll(',', ''));
              Navigator.of(context).pop(value);
            },
            child: const Text('Record payment'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (amount == null || !mounted) return;
    setState(() => _working = true);
    try {
      await ref.read(appStateProvider.notifier).markPayrollPaid(record.id, amount);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment recorded.')),
        );
      }
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _cancel(PayrollRecord record) async {
    final reason = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel payroll run?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'The payroll record stays in history with a Cancelled status. '
              'This is only possible when no payments have been recorded.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reason,
              decoration: const InputDecoration(labelText: 'Reason (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep payroll'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cancel payroll'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _working = true);
    try {
      await ref
          .read(appStateProvider.notifier)
          .cancelPayroll(record.id, reason: reason.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payroll cancelled.')),
        );
      }
    } catch (error) {
      _showError(error);
    } finally {
      reason.dispose();
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _deleteDraft(PayrollRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete payroll draft?'),
        content: const Text('This removes the draft permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _working = true);
    try {
      await ref.read(appStateProvider.notifier).deletePayrollDraft(record.id);
      if (mounted) context.go('${AppRoutes.system}/payroll');
    } catch (error) {
      _showError(error);
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _export(PayrollRecord record, AppState state) async {
    await ExportService.exportReportPdf(
      context,
      state,
      title: 'Payroll ${record.period}',
      sections: [
        (
          'Run summary',
          [
            ('Status', record.status),
            ('Period', '${AppFormatters.date(record.periodStart)} – ${AppFormatters.date(record.periodEnd)}'),
            ('Employees', '${record.totalEmployees}'),
            ('Gross salary', AppFormatters.currency(record.grossSalary, currency: record.baseCurrency)),
            ('Deductions', AppFormatters.currency(record.totalDeductions, currency: record.baseCurrency)),
            ('Net payroll', AppFormatters.currency(record.netPayroll, currency: record.baseCurrency)),
            ('Paid', AppFormatters.currency(record.paidAmount, currency: record.baseCurrency)),
            ('Outstanding', AppFormatters.currency(record.pendingAmount, currency: record.baseCurrency)),
            ('Approved by', record.approvedBy ?? '—'),
          ],
        ),
        (
          'Employee breakdown',
          [
            for (final item in record.items)
              (
                '${item.employeeName} (${item.employeeCode})',
                AppFormatters.currency(item.netSalary, currency: record.baseCurrency),
              ),
          ],
        ),
      ],
    );
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final record = state.payrollRecords.where((r) => r.id == widget.payrollId).firstOrNull;
    if (record == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Payroll Details')),
        body: MuallimEmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Payroll run not found',
          message: 'It may have been deleted or replaced by a restored backup.',
          actionLabel: 'Back to payroll',
          onAction: () => context.go('${AppRoutes.system}/payroll'),
        ),
      );
    }
    final currency = record.baseCurrency;
    final progress = record.netPayroll <= 0
        ? 0.0
        : (record.paidAmount / record.netPayroll).clamp(0.0, 1.0);
    final canPay = record.status != 'Cancelled' &&
        record.status != 'Draft' &&
        record.pendingAmount > 0.005 &&
        !_working;
    final sourceDocument = record.sourceDocumentId == null
        ? null
        : state.documents.where((d) => d.id == record.sourceDocumentId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payroll Details'),
        actions: [
          IconButton(
            tooltip: 'Export PDF',
            onPressed: _working ? null : () => _export(record, state),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          PopupMenuButton<String>(
            enabled: !_working,
            onSelected: (value) {
              if (value == 'cancel') _cancel(record);
              if (value == 'delete') _deleteDraft(record);
            },
            itemBuilder: (context) => [
              if (record.status != 'Cancelled' && record.paidAmount <= 0)
                const PopupMenuItem(value: 'cancel', child: Text('Cancel payroll')),
              if (record.status == 'Draft')
                const PopupMenuItem(value: 'delete', child: Text('Delete draft')),
            ],
          ),
        ],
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            record.period,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${AppFormatters.date(record.periodStart)} – ${AppFormatters.date(record.periodEnd)}',
                            style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    MuallimStatusBadge(label: record.status),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  AppFormatters.currency(record.netPayroll, currency: currency),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryGold,
                  ),
                ),
                const Text('Net payroll', style: TextStyle(color: AppColors.mutedText)),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 9,
                    backgroundColor: AppColors.elevatedCard,
                    color: AppColors.primaryGold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(progress * 100).round()}% paid  ·  ${AppFormatters.currency(record.pendingAmount, currency: currency)} outstanding',
                  style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                ),
                const SizedBox(height: 18),
                _row('Gross salary', AppFormatters.currency(record.grossSalary, currency: currency)),
                _row('Deductions', AppFormatters.currency(record.totalDeductions, currency: currency)),
                _row('Bonuses', AppFormatters.currency(record.totalBonuses, currency: currency)),
                _row('Overtime', AppFormatters.currency(record.totalOvertime, currency: currency)),
                _row('Advances', AppFormatters.currency(record.totalAdvances, currency: currency)),
                _row('Paid', AppFormatters.currency(record.paidAmount, currency: currency)),
                if (record.approvedAt != null)
                  _row('Approved', '${AppFormatters.date(record.approvedAt!)}  ·  ${record.approvedBy ?? '—'}'),
              ],
            ),
          ),
          if (canPay) ...[
            const SizedBox(height: 14),
            MuallimGoldButton(
              label: 'Record Payment',
              isLoading: _working,
              onPressed: () => _recordPayment(record),
            ),
          ],
          if (record.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            MuallimCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Notes', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(
                    record.notes,
                    style: const TextStyle(color: AppColors.secondaryText, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
          if (sourceDocument != null) ...[
            const SizedBox(height: 14),
            MuallimCard(
              onTap: () => DocumentService.preview(context, sourceDocument),
              child: Row(
                children: [
                  const Icon(Icons.picture_as_pdf, color: AppColors.error),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sourceDocument.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const Text(
                          'Source payroll PDF',
                          style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.visibility_outlined, size: 18),
                ],
              ),
            ),
          ],
          const SizedBox(height: 26),
          MuallimSectionHeader(
            title: 'Employee Salary Breakdown',
            subtitle: '${record.items.length} employee(s)',
          ),
          const SizedBox(height: 12),
          if (record.items.isEmpty)
            const MuallimCard(
              child: Text(
                'This payroll record has no employee lines.',
                style: TextStyle(color: AppColors.mutedText),
              ),
            )
          else
            ...record.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MuallimCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => context.push(
                    '${AppRoutes.system}/payroll/${record.id}/slip/${item.employeeId}',
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: AppColors.softGoldBackground,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            _initials(item.employeeName),
                            style: const TextStyle(
                              color: AppColors.deepGold,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.employeeName,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.employeeCode}  ·  ${AppFormatters.currency(item.paidAmount, currency: currency)} paid',
                              style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            AppFormatters.currency(item.netSalary, currency: currency),
                            style: const TextStyle(
                              color: AppColors.primaryGold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'View slip',
                            style: TextStyle(color: AppColors.mutedText, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.mutedText)),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts.first.isNotEmpty && parts.last.isNotEmpty) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isEmpty ? '?' : name[0].toUpperCase();
  }
}
