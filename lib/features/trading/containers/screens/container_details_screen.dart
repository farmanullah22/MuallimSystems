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

class ContainerDetailsScreen extends ConsumerWidget {
  const ContainerDetailsScreen({super.key, required this.containerId});
  final String containerId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final c = state.containers.where((e) => e.id == containerId).firstOrNull;
    if (c == null) return Scaffold(appBar: AppBar(), body: const MuallimEmptyState(icon: Icons.inventory_2_outlined, title: 'Container not found', message: 'This container record does not exist.'));
    final vehicles = state.vehicles.where((v) => c.vehicleIds.contains(v.id)).toList();
    final sharedPerCar = vehicles.isEmpty ? 0.0 : c.containerCost / vehicles.length;
    return Scaffold(
      appBar: AppBar(title: Text(c.containerNumber), actions: [IconButton(onPressed: () => context.push('${AppRoutes.trading}/containers/${c.id}/tracking'), icon: const Icon(Icons.timeline_outlined)), IconButton(onPressed: () => context.push('${AppRoutes.trading}/containers/add?id=${c.id}'), icon: const Icon(Icons.edit_outlined))]),
      body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
        MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children:[Expanded(child: Text(c.containerNumber, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))), MuallimStatusBadge(label: c.status)]), const SizedBox(height: 12), _row('Shipping Company', c.shippingCompany), _row('Route', '${c.departurePort} → ${c.destinationPort}'), _row('Departure', AppFormatters.date(c.departureDate)), _row('ETA', AppFormatters.date(c.estimatedArrival)), _row('Actual Arrival', c.actualArrival == null ? '—' : AppFormatters.date(c.actualArrival!)), _row('Container Cost', AppFormatters.currency(c.containerCost, currency: c.currency)), _row('Shared per Vehicle', AppFormatters.currency(sharedPerCar, currency: c.currency))])),
        const SizedBox(height: 16),
        const Text('Linked Vehicles', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        ...vehicles.map((v) => Padding(padding: const EdgeInsets.only(bottom: 10), child: MuallimCard(onTap: () => context.push('${AppRoutes.trading}/cars/${v.id}'), padding: const EdgeInsets.all(14), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v.title, style: const TextStyle(fontWeight: FontWeight.w600)), Text(v.chassisNumber, style: const TextStyle(color: AppColors.mutedText, fontSize: 12))])), Text(AppFormatters.currency(sharedPerCar, currency: c.currency), style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.w600))])))),
        if (vehicles.isEmpty) const MuallimEmptyState(icon: Icons.directions_car_outlined, title: 'No linked vehicles', message: 'Assign vehicles to this container to track allocation.'),
      ]),
    );
  }
  Widget _row(String l, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Text(l, style: const TextStyle(color: AppColors.mutedText))), Expanded(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w500)))]));
}
