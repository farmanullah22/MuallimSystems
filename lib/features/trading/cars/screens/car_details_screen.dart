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

class CarDetailsScreen extends ConsumerWidget {
  const CarDetailsScreen({super.key, required this.carId});
  final String carId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final v = state.vehicles.where((e) => e.id == carId).firstOrNull;
    if (v == null) return Scaffold(appBar: AppBar(), body: const MuallimEmptyState(icon: Icons.directions_car_outlined, title: 'Vehicle not found', message: 'This vehicle record does not exist.'));
    final expenses = state.vehicleExpenses.where((e) => e.vehicleId == v.id).toList();
    return DefaultTabController(length: 4, child: Scaffold(
      appBar: AppBar(title: Text(v.title), actions: [IconButton(onPressed: () => context.push('${AppRoutes.trading}/cars/add?id=${v.id}'), icon: const Icon(Icons.edit_outlined)), IconButton(onPressed: () async { final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(title: const Text('Delete Vehicle'), content: const Text('Delete this vehicle and related expenses?'), actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: const Text('Cancel')), TextButton(onPressed: ()=>Navigator.pop(context,true), child: const Text('Delete', style: TextStyle(color: AppColors.error)))])); if (ok == true) { ref.read(appStateProvider.notifier).deleteVehicle(v.id); if (context.mounted) context.pop(); } }, icon: const Icon(Icons.delete_outline, color: AppColors.error))], bottom: const TabBar(tabs: [Tab(text:'Overview'), Tab(text:'Expenses'), Tab(text:'Shipment'), Tab(text:'Documents')])),
      body: TabBarView(children: [
        ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
          if (v.imageUrl != null) ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.network(v.imageUrl!, height: 220, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, error, stackTrace) => Container(height:220, color: AppColors.elevatedCard, child: const Icon(Icons.directions_car, size: 56, color: AppColors.mutedText)))),
          const SizedBox(height: 16),
          MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children:[Expanded(child: Text(v.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800))), MuallimStatusBadge(label: v.status)]), const SizedBox(height: 12), _row('Year', '${v.year}'), _row('Chassis Number', v.chassisNumber), _row('Container', v.containerNumber), _row('Purchase Date', AppFormatters.date(v.purchaseDate)), _row('Total Investment', AppFormatters.currency(v.totalCost, currency: v.currency)), _row('Estimated Profit', v.profit == null ? 'Not sold yet' : AppFormatters.currency(v.profit!, currency: v.currency))])),
          const SizedBox(height: 16),
          MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Financial Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const SizedBox(height: 12), _row('Purchase Price', AppFormatters.currency(v.purchasePrice, currency: v.currency)), _row('Auction Fees', AppFormatters.currency(v.auctionFees, currency: v.currency)), _row('Japan Transport', AppFormatters.currency(v.japanTransport, currency: v.currency)), _row('Shipping', AppFormatters.currency(v.shippingCost, currency: v.currency)), _row('Customs', AppFormatters.currency(v.customs, currency: v.currency)), _row('Clearance', AppFormatters.currency(v.clearance, currency: v.currency)), _row('Other', AppFormatters.currency(v.otherCosts, currency: v.currency))])),
        ]),
        ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
          Row(children: [Expanded(child: Text('Expenses', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))), TextButton(onPressed: () => context.push('${AppRoutes.trading}/cars/${v.id}/expenses'), child: const Text('Manage', style: TextStyle(color: AppColors.primaryGold))) ]),
          const SizedBox(height: 8),
          ...expenses.map((e) => Padding(padding: const EdgeInsets.only(bottom:10), child: MuallimCard(padding: const EdgeInsets.all(14), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e.category, style: const TextStyle(fontWeight: FontWeight.w600)), Text('${e.description} • ${AppFormatters.date(e.date)}', style: const TextStyle(color: AppColors.mutedText, fontSize: 12))])), Text(AppFormatters.currency(e.amount, currency: e.currency), style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700))])))),
          if (expenses.isEmpty) const MuallimEmptyState(icon: Icons.receipt_long_outlined, title: 'No expenses', message: 'Add vehicle expenses to track total cost.'),
        ]),
        ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Shipment Timeline', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const SizedBox(height: 16), ...['Japan Auction','Japan Warehouse','Japan Port','In Transit','Ireland Port','Customs Clearance','Delivered'].map((s) { final active = v.status == s || (v.status == 'Arrived in Ireland' && s == 'Ireland Port') || (v.status == 'Sold' && s == 'Delivered'); return Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: [Icon(active ? Icons.check_circle : Icons.radio_button_unchecked, color: active ? AppColors.primaryGold : AppColors.mutedText), const SizedBox(width: 10), Text(s)])); })]))]),
        ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [MuallimCard(child: Column(children: const [_Doc('Auction Invoice.pdf'), _Doc('Export Documents.pdf'), _Doc('Shipping Documents.pdf'), _Doc('Customs Documents.pdf')]))]),
      ]),
    ));
  }
  Widget _row(String l, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Text(l, style: const TextStyle(color: AppColors.mutedText))), Expanded(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w500)))]));
}

class _Doc extends StatelessWidget { const _Doc(this.name); final String name; @override Widget build(BuildContext context)=>ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.description_outlined, color: AppColors.primaryGold), title: Text(name), trailing: const Icon(Icons.download_outlined)); }


