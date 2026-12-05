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

class VehicleExpensesScreen extends ConsumerWidget {
  const VehicleExpensesScreen({super.key, required this.carId});
  final String carId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(appStateProvider).vehicleExpenses.where((e) => e.vehicleId == carId).toList();
    final total = expenses.fold(0.0, (s, e) => s + e.amount);
    return Scaffold(
      appBar: AppBar(title: const Text('Vehicle Expenses'), actions: [IconButton(onPressed: () => _add(context, ref), icon: const Icon(Icons.add))]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(AppSpacing.screenPadding), child: MuallimCard(child: Row(children: [const Text('Total Expenses', style: TextStyle(color: AppColors.mutedText)), const Spacer(), Text(AppFormatters.currency(total), style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700, fontSize: 18))]))),
        Expanded(child: expenses.isEmpty ? const MuallimEmptyState(icon: Icons.receipt_long_outlined, title: 'No expenses', message: 'Add expenses to track this vehicle\'s total cost.') : ListView.separated(padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding,0,AppSpacing.screenPadding,24), itemCount: expenses.length, separatorBuilder: (_, _)=>const SizedBox(height:10), itemBuilder: (_, i) {
          final e = expenses[i];
          return MuallimCard(padding: const EdgeInsets.all(14), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e.category, style: const TextStyle(fontWeight: FontWeight.w600)), Text(e.description, style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)), Text('${AppFormatters.date(e.date)} • ${e.paymentMethod}', style: const TextStyle(color: AppColors.mutedText, fontSize: 12))])), Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(AppFormatters.currency(e.amount, currency: e.currency), style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)), IconButton(onPressed: () => ref.read(appStateProvider.notifier).deleteVehicleExpense(e.id), icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20))])]));
        })),
      ]),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final desc = TextEditingController(); final amount = TextEditingController(); String category = 'Purchase Price'; String payment = 'Bank Transfer'; String currency = 'USD';
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (ctx) => Padding(padding: EdgeInsets.only(left:20,right:20,top:20,bottom:MediaQuery.of(ctx).viewInsets.bottom+20), child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('Add Vehicle Expense', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const SizedBox(height:16),
      DropdownButtonFormField<String>(initialValue: category, decoration: const InputDecoration(labelText: 'Category'), items: const ['Purchase Price','Auction Fees','Japan Transportation','Export Fees','Shipping Cost','Customs','Clearance','Ireland Transportation','Other Expenses'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>category=v??category),
      const SizedBox(height:12), TextField(controller: desc, decoration: const InputDecoration(labelText: 'Description')),
      const SizedBox(height:12), TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount')),
      const SizedBox(height:12), DropdownButtonFormField<String>(initialValue: currency, decoration: const InputDecoration(labelText: 'Currency'), items: const ['USD','EUR','PKR','JPY'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>currency=v??currency),
      const SizedBox(height:12), DropdownButtonFormField<String>(initialValue: payment, decoration: const InputDecoration(labelText: 'Payment Method'), items: const ['Cash','Bank Transfer','Credit/Debit Card','Other'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>payment=v??payment),
      const SizedBox(height:16), ElevatedButton(onPressed: () { if (AppValidators.amount(amount.text) != null) return; ref.read(appStateProvider.notifier).addVehicleExpense(VehicleExpense(id: const Uuid().v4(), vehicleId: carId, category: category, description: desc.text.trim(), amount: double.parse(amount.text), currency: currency, date: DateTime.now(), paymentMethod: payment)); Navigator.pop(ctx); }, child: const Text('Save Expense')),
    ]))));
  }
}

