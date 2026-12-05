import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_states.dart';

class ContainerTrackingScreen extends ConsumerWidget {
  const ContainerTrackingScreen({super.key, required this.containerId});
  final String containerId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(appStateProvider).containers.where((e) => e.id == containerId).firstOrNull;
    if (c == null) return Scaffold(appBar: AppBar(), body: const MuallimEmptyState(icon: Icons.local_shipping_outlined, title: 'Container not found', message: 'Tracking unavailable.'));
    final steps = ['Japan Auction', 'Japan Warehouse', 'Japan Port', 'In Transit', 'Ireland Port', 'Customs Clearance', 'Delivered'];
    final currentIndex = steps.indexWhere((s) => c.status.toLowerCase().contains(s.toLowerCase().split(' ').last)) ;
    final activeIndex = currentIndex == -1 ? (c.status == 'At Japan Port' ? 2 : c.status == 'In Transit' ? 3 : c.status == 'Delivered' ? 6 : 3) : currentIndex;
    return Scaffold(
      appBar: AppBar(title: const Text('Container Tracking')),
      body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
        MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(c.containerNumber, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)), const SizedBox(height: 6), Text('${c.departurePort} → ${c.destinationPort}', style: const TextStyle(color: AppColors.secondaryText)), const SizedBox(height: 12), LinearProgressIndicator(value: (activeIndex + 1) / steps.length, minHeight: 8, borderRadius: BorderRadius.circular(8), backgroundColor: AppColors.elevatedCard, color: AppColors.primaryGold), const SizedBox(height: 8), Text('Current status: ${c.status}', style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.w600))])),
        const SizedBox(height: 16),
        ...List.generate(steps.length, (i) {
          final done = i <= activeIndex;
          return Padding(padding: const EdgeInsets.only(bottom: 10), child: MuallimCard(borderColor: done ? AppColors.primaryGold.withValues(alpha: 0.4) : null, padding: const EdgeInsets.all(14), child: Row(children: [Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? AppColors.primaryGold : AppColors.mutedText), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(steps[i], style: const TextStyle(fontWeight: FontWeight.w600)), Text(i <= activeIndex ? 'Completed/Current' : 'Pending', style: const TextStyle(color: AppColors.mutedText, fontSize: 12))])), Text(i == 0 ? AppFormatters.date(c.departureDate) : i == steps.length-1 ? (c.actualArrival != null ? AppFormatters.date(c.actualArrival!) : 'ETA ${AppFormatters.shortDate(c.estimatedArrival)}') : '', style: const TextStyle(color: AppColors.mutedText, fontSize: 12))])));
        }),
      ]),
    );
  }
}
