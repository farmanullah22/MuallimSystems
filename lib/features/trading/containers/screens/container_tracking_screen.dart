import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/services/financial_calculator.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_states.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';
import '../../widgets/trading_helpers.dart';

class ContainerTrackingScreen extends ConsumerWidget {
  const ContainerTrackingScreen({super.key, required this.containerId});
  final String containerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final container =
        state.containers.where((item) => item.id == containerId).firstOrNull;
    if (container == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const MuallimEmptyState(
          icon: Icons.local_shipping_outlined,
          title: 'Container not found',
          message: 'Tracking is unavailable because this container no longer exists.',
        ),
      );
    }

    final baseCurrency = state.settings.baseCurrency;
    final vehicles =
        state.vehicles.where((vehicle) => container.vehicleIds.contains(vehicle.id)).toList();
    final activeIndex = containerStepIndex(container.status);
    final progress = containerProgress(container.status);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Container Tracking'),
        actions: [
          IconButton(
            tooltip: 'Container details',
            onPressed: () =>
                context.push('${AppRoutes.trading}/containers/${container.id}'),
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        container.containerNumber,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                    ),
                    MuallimStatusBadge(label: container.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  container.shippingCompany.isEmpty
                      ? 'Shipping company not set'
                      : container.shippingCompany,
                  style: const TextStyle(color: AppColors.secondaryText),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  '${container.departurePort} → ${container.destinationPort}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.md),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 9,
                  borderRadius: BorderRadius.circular(9),
                  backgroundColor: AppColors.elevatedCard,
                  color: progress >= 1 ? AppColors.success : AppColors.primaryGold,
                ),
                const SizedBox(height: 7),
                Text(
                  '${(progress * 100).round()}% of journey · ${vehicles.length} vehicle${vehicles.length == 1 ? '' : 's'}',
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: 20,
                  runSpacing: 6,
                  children: [
                    _metric('Departed', AppFormatters.date(container.departureDate)),
                    _metric('ETA', AppFormatters.date(container.estimatedArrival)),
                    _metric(
                      'Actual arrival',
                      container.actualArrival == null
                          ? 'Pending'
                          : AppFormatters.date(container.actualArrival!),
                    ),
                    _metric(
                      'Container cost',
                      AppFormatters.currency(
                        FinancialCalculator.containerCost(state, container),
                        currency: baseCurrency,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text(
            'Journey timeline',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.md),
          ...List.generate(kContainerStatuses.length, (index) {
            final step = kContainerStatuses[index];
            final done = index < activeIndex;
            final current = index == activeIndex;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: MuallimCard(
                borderColor: current
                    ? AppColors.primaryGold.withValues(alpha: 0.45)
                    : done
                        ? AppColors.success.withValues(alpha: 0.3)
                        : null,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Icon(
                      done
                          ? Icons.check_circle
                          : current
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                      color: done
                          ? AppColors.success
                          : current
                              ? AppColors.primaryGold
                              : AppColors.mutedText,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            step,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            done
                                ? 'Completed'
                                : current
                                    ? 'Current stage'
                                    : 'Pending',
                            style: const TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (index == 0)
                      Text(
                        AppFormatters.date(container.departureDate),
                        style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                      )
                    else if (index == kContainerStatuses.length - 1)
                      Text(
                        container.actualArrival != null
                            ? AppFormatters.date(container.actualArrival!)
                            : 'ETA ${AppFormatters.shortDate(container.estimatedArrival)}',
                        style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: AppSpacing.md),
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Vehicles on board',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (vehicles.isNotEmpty)
                      TextButton(
                        onPressed: () =>
                            context.push('${AppRoutes.trading}/containers/${container.id}'),
                        child: const Text('Manage'),
                      ),
                  ],
                ),
                if (vehicles.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      'No vehicles assigned to this container yet.',
                      style: TextStyle(color: AppColors.mutedText),
                    ),
                  )
                else
                  ...vehicles.map(
                    (vehicle) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.directions_car_outlined,
                        color: AppColors.primaryGold,
                      ),
                      title: Text(vehicle.title),
                      subtitle: Text(
                        '${vehicle.chassisNumber} · ${vehicle.status}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('${AppRoutes.trading}/cars/${vehicle.id}'),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _metric(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label ', style: const TextStyle(color: AppColors.mutedText, fontSize: 11)),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
