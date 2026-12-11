import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../data/services/financial_calculator.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_states.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';
import '../../widgets/trading_helpers.dart';

class ContainerDetailsScreen extends ConsumerWidget {
  const ContainerDetailsScreen({super.key, required this.containerId});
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
          icon: Icons.inventory_2_outlined,
          title: 'Container not found',
          message: 'This container record does not exist or has been deleted.',
        ),
      );
    }

    final baseCurrency = state.settings.baseCurrency;
    final vehicles = state.vehicles
        .where((vehicle) => container.vehicleIds.contains(vehicle.id))
        .toList();
    final missingAssignments =
        container.vehicleIds.where((id) => vehicles.every((v) => v.id != id)).length;
    final costBase = FinancialCalculator.containerCost(state, container);
    final sharedPerVehicle = vehicles.isEmpty ? 0.0 : costBase / vehicles.length;
    final vehiclesCost = vehicles.fold<double>(
      0,
      (sum, vehicle) => sum + FinancialCalculator.vehicleCost(state, vehicle),
    );
    final progress = containerProgress(container.status);

    return Scaffold(
      appBar: AppBar(
        title: Text(container.containerNumber),
        actions: [
          IconButton(
            tooltip: 'Tracking',
            onPressed: () => context.push(
              '${AppRoutes.trading}/containers/${container.id}/tracking',
            ),
            icon: const Icon(Icons.timeline_outlined),
          ),
          IconButton(
            tooltip: 'Edit container',
            onPressed: () => context.push(
              '${AppRoutes.trading}/containers/add?id=${container.id}',
            ),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete container',
            onPressed: () => _delete(context, ref, container),
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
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
                _row('Route', '${container.departurePort} → ${container.destinationPort}'),
                _row('Departure', AppFormatters.date(container.departureDate)),
                _row('ETA', AppFormatters.date(container.estimatedArrival)),
                _row(
                  'Actual arrival',
                  container.actualArrival == null
                      ? 'Pending'
                      : AppFormatters.date(container.actualArrival!),
                ),
                _row(
                  'Container cost',
                  AppFormatters.currency(container.containerCost, currency: container.currency),
                ),
                _row(
                  'Container cost (base)',
                  AppFormatters.currency(costBase, currency: baseCurrency),
                ),
                _row(
                  'Shared per vehicle',
                  vehicles.isEmpty
                      ? 'No vehicles assigned'
                      : AppFormatters.currency(sharedPerVehicle, currency: baseCurrency),
                ),
                _row(
                  'Vehicles cost (base)',
                  AppFormatters.currency(vehiclesCost, currency: baseCurrency),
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
                  '${(progress * 100).round()}% of journey · ${container.status}',
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                ),
                if (container.notes.trim().isNotEmpty) ...[
                  const Divider(height: AppSpacing.xl),
                  const Text(
                    'Notes',
                    style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(container.notes),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryGold,
                    foregroundColor: const Color(0xFF171104),
                  ),
                  onPressed: () =>
                      _assignVehicles(context, ref, state, container),
                  icon: const Icon(Icons.playlist_add_check_rounded),
                  label: const Text('Assign vehicles'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () => context.push(
                  '${AppRoutes.trading}/containers/${container.id}/tracking',
                ),
                icon: const Icon(Icons.timeline_outlined),
                label: const Text('Track'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Assigned vehicles (${vehicles.length})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              if (missingAssignments > 0)
                Text(
                  '$missingAssignments missing',
                  style: const TextStyle(color: AppColors.error, fontSize: 11),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (vehicles.isEmpty)
            MuallimEmptyState(
              icon: Icons.directions_car_outlined,
              title: 'No vehicles assigned',
              message: 'Assign vehicles to this container to track the shipment and shared cost.',
              actionLabel: 'Assign vehicles',
              onAction: () => _assignVehicles(context, ref, state, container),
            )
          else
            ...vehicles.map(
              (vehicle) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: MuallimCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Open vehicle',
                        onPressed: () =>
                            context.push('${AppRoutes.trading}/cars/${vehicle.id}'),
                        icon: const Icon(
                          Icons.directions_car_outlined,
                          color: AppColors.primaryGold,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              vehicle.title,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '${vehicle.chassisNumber} · ${vehicle.status}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            AppFormatters.currency(
                              FinancialCalculator.vehicleCost(state, vehicle),
                              currency: baseCurrency,
                            ),
                            style: const TextStyle(
                              color: AppColors.primaryGold,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove from container',
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                _removeVehicle(context, ref, container, vehicle),
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              color: AppColors.error,
                              size: 19,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Future<void> _assignVehicles(
    BuildContext context,
    WidgetRef ref,
    AppState state,
    ShippingContainer container,
  ) async {
    if (state.vehicles.isEmpty) {
      showTradingError(context, 'Add vehicles before assigning them to a container.');
      return;
    }
    final selected = await showDialog<Set<String>>(
      context: context,
      builder: (_) => _AssignVehiclesDialog(
        vehicles: state.vehicles,
        initiallySelected: container.vehicleIds.toSet(),
      ),
    );
    if (selected == null) return;
    try {
      await ref
          .read(appStateProvider.notifier)
          .assignVehiclesToContainer(container.id, selected.toList());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Container vehicle assignments updated.')),
        );
      }
    } catch (error) {
      if (context.mounted) showTradingError(context, error);
    }
  }

  Future<void> _removeVehicle(
    BuildContext context,
    WidgetRef ref,
    ShippingContainer container,
    Vehicle vehicle,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove vehicle?'),
        content: Text(
          'Remove ${vehicle.title} (${vehicle.chassisNumber}) from '
          '${container.containerNumber}? The vehicle will stay in inventory.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(appStateProvider.notifier)
          .removeVehicleFromContainer(container.id, vehicle.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vehicle removed from container.')),
        );
      }
    } catch (error) {
      if (context.mounted) showTradingError(context, error);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    ShippingContainer container,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete container?'),
        content: Text(
          'Delete ${container.containerNumber}? Containers with vehicles assigned must '
          'have those vehicles removed first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(appStateProvider.notifier).deleteContainer(container.id);
      if (context.mounted) context.pop();
    } catch (error) {
      if (context.mounted) showTradingError(context, error);
    }
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.mutedText)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssignVehiclesDialog extends StatefulWidget {
  const _AssignVehiclesDialog({
    required this.vehicles,
    required this.initiallySelected,
  });

  final List<Vehicle> vehicles;
  final Set<String> initiallySelected;

  @override
  State<_AssignVehiclesDialog> createState() => _AssignVehiclesDialogState();
}

class _AssignVehiclesDialogState extends State<_AssignVehiclesDialog> {
  late final Set<String> _selected;

  @override
  void initState() {
    super.initState();
    // Keep only vehicles that actually exist; stale ids are cleaned up when the
    // assignment is saved.
    _selected = widget.vehicles
        .where((vehicle) => widget.initiallySelected.contains(vehicle.id))
        .map((vehicle) => vehicle.id)
        .toSet();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Assign vehicles'),
      content: SizedBox(
        width: 440,
        height: 420,
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  '${_selected.length} selected',
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(
                    () => _selected.addAll(widget.vehicles.map((v) => v.id)),
                  ),
                  child: const Text('Select all'),
                ),
                TextButton(
                  onPressed: () => setState(_selected.clear),
                  child: const Text('Clear'),
                ),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                children: [
                  for (final vehicle in widget.vehicles)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _selected.contains(vehicle.id),
                      title: Text(vehicle.title),
                      subtitle: Text(
                        '${vehicle.chassisNumber} · ${vehicle.status}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      onChanged: (checked) => setState(() {
                        if (checked == true) {
                          _selected.add(vehicle.id);
                        } else {
                          _selected.remove(vehicle.id);
                        }
                      }),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_selected),
          child: const Text('Save assignments'),
        ),
      ],
    );
  }
}
