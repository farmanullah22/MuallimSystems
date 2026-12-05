import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_states.dart';

class CompanyExpensesScreen extends ConsumerWidget {
  const CompanyExpensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txs = ref.watch(appStateProvider).companyTransactions.where((t) => t.type == TransactionType.expense).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Company Expenses'), actions: [IconButton(onPressed: () => _add(context, ref), icon: const Icon(Icons.add))]),
      body: txs.isEmpty ? const MuallimEmptyState(icon: Icons.request_quote_outlined, title: 'No company expenses', message: 'Add company expenses to track operations.') : ListView.separated(padding: const EdgeInsets.all(AppSpacing.screenPadding), itemCount: txs.length, separatorBuilder: (_, _)=>const SizedBox(height:10), itemBuilder: (_, i) {
        final t = txs[i];
        return MuallimCard(padding: const EdgeInsets.all(14), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600)), Text('${t.category} • ${AppFormatters.date(t.date)}', style: const TextStyle(color: AppColors.mutedText, fontSize: 12))])), Text(AppFormatters.currency(t.amount, currency: t.currency), style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)), IconButton(onPressed: () => ref.read(appStateProvider.notifier).deleteCompanyTransaction(t.id), icon: const Icon(Icons.delete_outline, color: AppColors.error))]));
      }),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final title = TextEditingController(); final amount = TextEditingController(); String category = 'Office'; String payment = 'Bank Transfer';
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (ctx) => Padding(padding: EdgeInsets.only(left:20,right:20,top:20,bottom:MediaQuery.of(ctx).viewInsets.bottom+20), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('Add Company Expense', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const SizedBox(height: 16),
      TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')), const SizedBox(height: 12),
      TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount')), const SizedBox(height: 12),
      DropdownButtonFormField<String>(initialValue: category, decoration: const InputDecoration(labelText: 'Category'), items: const ['Office','Utilities','Transportation','Employee Expenses','Equipment','Maintenance','Other'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>category=v??'Office'), const SizedBox(height: 12),
      DropdownButtonFormField<String>(initialValue: payment, decoration: const InputDecoration(labelText: 'Payment Method'), items: const ['Cash','Bank Transfer','Credit/Debit Card','Other'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>payment=v??'Bank Transfer'), const SizedBox(height: 16),
      ElevatedButton(onPressed: () { if (title.text.trim().isEmpty || AppValidators.amount(amount.text) != null) return; ref.read(appStateProvider.notifier).addCompanyTransaction(MoneyTransaction(id: const Uuid().v4(), title: title.text.trim(), category: category, amount: double.parse(amount.text), currency: 'USD', date: DateTime.now(), paymentMethod: payment, type: TransactionType.expense)); Navigator.pop(ctx); }, child: const Text('Save Expense')),
    ])));
  }
}

