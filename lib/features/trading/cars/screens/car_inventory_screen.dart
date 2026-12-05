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

class CarInventoryScreen extends ConsumerStatefulWidget {
  const CarInventoryScreen({super.key});
  @override
  ConsumerState<CarInventoryScreen> createState() => _CarInventoryScreenState();
}

class _CarInventoryScreenState extends ConsumerState<CarInventoryScreen> {
  String _query = '';
  String _status = 'All';
  @override
  Widget build(BuildContext context) {
    final cars = ref.watch(appStateProvider).vehicles.where((v) {
      final q = _query.toLowerCase();
      return (v.title.toLowerCase().contains(q) || v.chassisNumber.toLowerCase().contains(q) || v.containerNumber.toLowerCase().contains(q)) && (_status == 'All' || v.status == _status);
    }).toList();
    final statuses = ['All','Purchased','At Warehouse','At Japan Port','In Transit','Arrived in Ireland','Customs Clearance','Delivered','Sold'];
    return Scaffold(
      appBar: AppBar(title: const Text('Car Inventory'), actions: [IconButton(onPressed: () => context.push('${AppRoutes.trading}/cars/add'), icon: const Icon(Icons.add))]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(AppSpacing.screenPadding), child: Column(children: [
          TextField(decoration: const InputDecoration(hintText: 'Search make, model, chassis, container', prefixIcon: Icon(Icons.search)), onChanged: (v)=>setState(()=>_query=v)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(initialValue: _status, decoration: const InputDecoration(labelText: 'Status'), items: statuses.map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>setState(()=>_status=v??'All')),
        ])),
        Expanded(child: cars.isEmpty ? const MuallimEmptyState(icon: Icons.directions_car_outlined, title: 'No vehicles found', message: 'Add a vehicle or adjust your filters.') : ListView.separated(padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding,0,AppSpacing.screenPadding,24), itemCount: cars.length, separatorBuilder: (_, _)=>const SizedBox(height:12), itemBuilder: (_, i) {
          final v = cars[i];
          return MuallimCard(onTap: () => context.push('${AppRoutes.trading}/cars/${v.id}'), padding: const EdgeInsets.all(14), child: Row(children: [
            Container(width: 88, height: 72, decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: AppColors.elevatedCard, image: v.imageUrl != null ? DecorationImage(image: NetworkImage(v.imageUrl!), fit: BoxFit.cover) : null), child: v.imageUrl == null ? const Icon(Icons.directions_car, color: AppColors.mutedText) : null),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v.title, style: const TextStyle(fontWeight: FontWeight.w700)), Text('Chassis: ${v.chassisNumber}', style: const TextStyle(color: AppColors.mutedText, fontSize: 12)), Text('Container: ${v.containerNumber}', style: const TextStyle(color: AppColors.mutedText, fontSize: 12)), const SizedBox(height: 6), Text(AppFormatters.currency(v.purchasePrice, currency: v.currency), style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.w600))])),
            MuallimStatusBadge(label: v.status),
          ]));
        })),
      ]),
    );
  }
}

