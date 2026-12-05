import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../data/models/models.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';

class PayrollReviewScreen extends StatefulWidget {
  const PayrollReviewScreen({super.key});
  @override
  State<PayrollReviewScreen> createState() => _PayrollReviewScreenState();
}

class _PayrollReviewScreenState extends State<PayrollReviewScreen> {
  late final List<PayrollExtractionRow> rows;
  @override
  void initState() {
    super.initState();
    rows = [
      PayrollExtractionRow(employeeName: 'Ahmed Hassan', employeeId: 'MS-001', baseSalary: 1800, allowances: 250, deductions: 120, matched: true),
      PayrollExtractionRow(employeeName: 'Sara Khan', employeeId: 'MS-002', baseSalary: 1500, allowances: 200, deductions: 90, matched: true),
      PayrollExtractionRow(employeeName: 'Bilal Raza', employeeId: 'MS-003', baseSalary: 1300, allowances: 150, deductions: 70, matched: true, uncertain: true),
      PayrollExtractionRow(employeeName: 'Unknown Employee', employeeId: 'MS-999', baseSalary: 1000, allowances: 80, deductions: 50, matched: false),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payroll Review')),
      body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
        MuallimCard(child: const Row(children: [Icon(Icons.info_outline, color: AppColors.warning), SizedBox(width: 10), Expanded(child: Text('Review extracted values before approval. OCR results are not automatically approved financial records.', style: TextStyle(color: AppColors.secondaryText)))])),
        const SizedBox(height: 16),
        ...rows.map((r) => Padding(padding: const EdgeInsets.only(bottom: 12), child: MuallimCard(borderColor: !r.matched ? AppColors.error.withValues(alpha: 0.5) : r.uncertain ? AppColors.warning.withValues(alpha: 0.5) : null, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(r.employeeName, style: const TextStyle(fontWeight: FontWeight.w700))), MuallimStatusBadge(label: !r.matched ? 'Unmatched' : r.uncertain ? 'Needs Review' : 'Matched')]),
          const SizedBox(height: 8), Text('Employee ID: ${r.employeeId}', style: const TextStyle(color: AppColors.mutedText)),
          const SizedBox(height: 12),
          Row(children: [Expanded(child: _field('Base', r.baseSalary, (v)=>r.baseSalary=v)), const SizedBox(width: 8), Expanded(child: _field('Allow', r.allowances, (v)=>r.allowances=v)), const SizedBox(width: 8), Expanded(child: _field('Deduct', r.deductions, (v)=>r.deductions=v))]),
          const SizedBox(height: 10), Align(alignment: Alignment.centerRight, child: Text('Net: \$${r.netSalary.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.w700))),
        ])))),
        MuallimGoldButton(label: 'Validate Payroll', onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payroll validated. Review highlighted records.')))),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Draft saved.'))), child: const Text('Save Draft')),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payroll approved.'))); context.go(AppRoutes.system); }, child: const Text('Approve Payroll')),
      ]),
    );
  }

  Widget _field(String label, double value, ValueChanged<double> onChanged) => TextFormField(initialValue: value.toStringAsFixed(0), keyboardType: TextInputType.number, decoration: InputDecoration(labelText: label), onChanged: (v) => setState(() => onChanged(double.tryParse(v) ?? value)));
}
