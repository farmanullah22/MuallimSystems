import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/services/export_service.dart';
import '../../../data/services/financial_calculator.dart';
import '../../../shared/widgets/muallim_card.dart';

class ExportDataScreen extends ConsumerStatefulWidget {
  const ExportDataScreen({super.key});

  @override
  ConsumerState<ExportDataScreen> createState() => _ExportDataScreenState();
}

class _ExportDataScreenState extends ConsumerState<ExportDataScreen> {
  bool _busy = false;

  Future<void> _run(Future<bool> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _exportPdf() async {
    final state = ref.read(appStateProvider);
    final currency = state.settings.baseCurrency;
    final personalIncome = FinancialCalculator.income(state);
    final personalExpense = FinancialCalculator.expense(state);
    final companyIncome = FinancialCalculator.income(state, company: true);
    final companyExpense = FinancialCalculator.expense(state, company: true);
    final payroll = state.payrollRecords.fold<double>(0, (s, r) => s + FinancialCalculator.payroll(state, r));
    final vehicleCost = state.vehicles.fold<double>(0, (s, v) => s + FinancialCalculator.vehicleCost(state, v));
    final vehicleSales = state.vehicles.fold<double>(0, (s, v) => s + FinancialCalculator.vehicleSale(state, v));
    final vehicleProfit = state.vehicles.fold<double>(0, (s, v) => s + FinancialCalculator.vehicleProfit(state, v));
    final containerCost = state.containers.fold<double>(0, (s, c) => s + FinancialCalculator.containerCost(state, c));
    final missingRates = FinancialCalculator.missingRateCount(state);

    String money(double v) => AppFormatters.currency(v, currency: currency);

    return ExportService.exportReportPdf(
      context,
      state,
      title: 'Financial Summary',
      sections: [
        (
          'Personal finance (normalized to $currency)',
          [
            ('Income', money(personalIncome)),
            ('Expenses', money(personalExpense)),
            ('Net', money(personalIncome - personalExpense)),
            ('Transactions', '${state.personalTransactions.length}'),
          ],
        ),
        (
          'Company finance (normalized to $currency)',
          [
            ('Income', money(companyIncome)),
            ('Expenses', money(companyExpense)),
            ('Net', money(companyIncome - companyExpense)),
            ('Transactions', '${state.companyTransactions.length}'),
          ],
        ),
        (
          'Trading / operations',
          [
            ('Vehicles', '${state.vehicles.length}'),
            ('Vehicle cost basis', money(vehicleCost)),
            ('Vehicle sales (recorded)', money(vehicleSales)),
            ('Realized vehicle profit', money(vehicleProfit)),
            ('Container cost', money(containerCost)),
            ('Payroll net (records)', money(payroll)),
          ],
        ),
        (
          'Data quality',
          [
            ('Missing exchange-rate conversions', '$missingRates'),
            ('Exchange rates configured', '${state.exchangeRates.length}'),
            ('Documents stored', '${state.documents.length}'),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final currency = state.settings.baseCurrency;

    return Scaffold(
      appBar: AppBar(title: const Text('Export Data')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Export local data', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  'Exports are generated from the current local workspace data. Amounts that use stored base values are normalized to $currency where applicable.',
                  style: const TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _ExportTile(
            icon: Icons.table_view_outlined,
            title: 'Personal transactions (CSV)',
            subtitle: 'Exports ${state.personalTransactions.length} personal transactions with original and base amounts.',
            busy: _busy,
            onTap: () => _run(() => ExportService.exportTransactionsCsv(context, ref.read(appStateProvider), company: false)),
          ),
          const SizedBox(height: 10),
          _ExportTile(
            icon: Icons.table_chart_outlined,
            title: 'Company transactions (CSV)',
            subtitle: 'Exports ${state.companyTransactions.length} company transactions with original and base amounts.',
            busy: _busy,
            onTap: () => _run(() => ExportService.exportTransactionsCsv(context, ref.read(appStateProvider), company: true)),
          ),
          const SizedBox(height: 10),
          _ExportTile(
            icon: Icons.grid_on_outlined,
            title: 'Full workspace export (Excel)',
            subtitle: 'Includes transactions, employees, payroll, vehicles, containers, and budgets. No cloud upload.',
            busy: _busy,
            onTap: () => _run(() => ExportService.exportAllExcel(context, ref.read(appStateProvider))),
          ),
          const SizedBox(height: 10),
          _ExportTile(
            icon: Icons.picture_as_pdf_outlined,
            title: 'Financial summary (PDF)',
            subtitle: 'Creates a PDF summary using real calculated totals from current local records.',
            busy: _busy,
            onTap: () => _run(_exportPdf),
          ),
          const SizedBox(height: 14),
          const Text(
            'Note: there is no document-archive ZIP export in this offline build. Use Backup & Restore for a full JSON backup, or Documents to manage individual files.',
            style: TextStyle(color: AppColors.mutedText, fontSize: 11.5, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _ExportTile extends StatelessWidget {
  const _ExportTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.busy,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MuallimCard(
      onTap: busy ? null : onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.softGoldBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.18)),
            ),
            child: Icon(icon, color: AppColors.deepGold, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 3),
                Text(subtitle, style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5, height: 1.4)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText),
        ],
      ),
    );
  }
}
