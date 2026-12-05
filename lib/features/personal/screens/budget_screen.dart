import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final budgets = [
      ('Food', 600.0, 420.0),
      ('Transportation', 250.0, 190.0),
      ('Utilities', 350.0, 240.0),
      ('Travel', 1000.0, 860.0),
      ('Shopping', 400.0, 310.0),
    ];
    final total = budgets.fold(0.0, (s, e) => s + e.$2);
    final spent = budgets.fold(0.0, (s, e) => s + e.$3);
    return Scaffold(
      appBar: AppBar(title: const Text('Budget Management')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Monthly Budget', style: TextStyle(color: AppColors.mutedText)),
              const SizedBox(height: 8),
              Text(AppFormatters.currency(total), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.lightGold)),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: spent / total, minHeight: 8, borderRadius: BorderRadius.circular(8), backgroundColor: AppColors.elevatedCard, color: AppColors.primaryGold),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Spent: ${AppFormatters.currency(spent)}', style: const TextStyle(color: AppColors.secondaryText)), Text('Remaining: ${AppFormatters.currency(total - spent)}', style: const TextStyle(color: AppColors.success))]),
            ]),
          ),
          const SizedBox(height: 20),
          const MuallimSectionHeader(title: 'Category Budgets'),
          const SizedBox(height: 12),
          ...budgets.map((b) {
            final progress = b.$3 / b.$2;
            final over = progress > 0.9;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Text(b.$1, style: const TextStyle(fontWeight: FontWeight.w600))), Text('${AppFormatters.currency(b.$3)} / ${AppFormatters.currency(b.$2)}', style: const TextStyle(color: AppColors.mutedText, fontSize: 12))]),
                const SizedBox(height: 10),
                LinearProgressIndicator(value: progress.clamp(0, 1), minHeight: 7, borderRadius: BorderRadius.circular(8), backgroundColor: AppColors.elevatedCard, color: over ? AppColors.warning : AppColors.primaryGold),
                const SizedBox(height: 6),
                Text('Remaining ${AppFormatters.currency((b.$2 - b.$3).clamp(0, double.infinity))}', style: TextStyle(color: over ? AppColors.warning : AppColors.secondaryText, fontSize: 12)),
              ])),
            );
          }),
        ],
      ),
    );
  }
}
