import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';

class ContainerManagementScreen extends ConsumerWidget {
  const ContainerManagementScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final containers = ref.watch(appStateProvider).containers;
    return Scaffold(
      appBar: AppBar(title: const Text('Container Management'), actions: [IconButton(onPressed: () => context.push('${AppRoutes.trading}/containers/add'), icon: const Icon(Icons.add))]),
      body: ListView.separated(padding: const EdgeInsets.all(AppSpacing.screenPadding), itemCount: containers.length, separatorBuilder: (_, _)=>const SizedBox(height:12), itemBuilder: (_, i) {
        final c = containers[i];
        return MuallimCard(onTap: () => context.push('${AppRoutes.trading}/containers/${c.id}'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(c.containerNumber, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))), MuallimStatusBadge(label: c.status)]),
          const SizedBox(height: 8), Text('${c.departurePort} → ${c.destinationPort}', style: const TextStyle(color: AppColors.secondaryText)),
          const SizedBox(height: 12),
          Row(children: [Expanded(child: _meta('Cars', '${c.vehicleIds.length}')), Expanded(child: _meta('ETA', AppFormatters.date(c.estimatedArrival))), Expanded(child: _meta('Cost', AppFormatters.compactCurrency(c.containerCost, currency: c.currency)))]),
        ]));
      }),
    );
  }
  Widget _meta(String l, String v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: const TextStyle(color: AppColors.mutedText, fontSize: 11)), const SizedBox(height: 4), Text(v, style: const TextStyle(fontWeight: FontWeight.w600))]);
}

