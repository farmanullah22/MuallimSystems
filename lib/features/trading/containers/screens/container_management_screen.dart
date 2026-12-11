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

class ContainerManagementScreen extends ConsumerStatefulWidget {
  const ContainerManagementScreen({super.key});
  @override
  ConsumerState<ContainerManagementScreen> createState() =>
      _ContainerManagementScreenState();
}

class _ContainerManagementScreenState
    extends ConsumerState<ContainerManagementScreen> {
  String _query = '';
  String _status = 'All';
  String _sort = 'Newest departure';

  static const _sortOptions = ['Newest departure', 'Oldest departure', 'Number A-Z'];

  List<ShippingContainer> _filtered(List<ShippingContainer> containers) {
    final query = _query.trim().toLowerCase();
    final list = containers.where((container) {
      final matchesStatus = _status == 'All' || container.status == _status;
      if (!matchesStatus) return false;
      if (query.isEmpty) return true;
      return container.containerNumber.toLowerCase().contains(query) ||
          container.shippingCompany.toLowerCase().contains(query) ||
          container.departurePort.toLowerCase().contains(query) ||
          container.destinationPort.toLowerCase().contains(query);
    }).toList();

    switch (_sort) {
      case 'Oldest departure':
        list.sort((a, b) => a.departureDate.compareTo(b.departureDate));
        break;
      case 'Number A-Z':
        list.sort(
          (a, b) => a.containerNumber
              .toLowerCase()
              .compareTo(b.containerNumber.toLowerCase()),
        );
        break;
      default:
        list.sort((a, b) => b.departureDate.compareTo(a.departureDate));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final baseCurrency = state.settings.baseCurrency;
    final containers = _filtered(state.containers);
    final totalCost = state.containers.fold<double>(
      0,
      (sum, container) => sum + FinancialCalculator.containerCost(state, container),
    );
    final inTransit = state.containers
        .where((container) => container.status == 'In Transit')
        .length;
    final assignedVehicles = state.containers.fold<int>(
      0,
      (sum, container) => sum + container.vehicleIds.length,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Container Management'),
        actions: [
          IconButton(
            tooltip: 'Add container',
            onPressed: () => context.push('${AppRoutes.trading}/containers/add'),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          _summary(
            baseCurrency,
            totalCost,
            inTransit,
            assignedVehicles,
          ),
          const SizedBox(height: AppSpacing.lg),
          MuallimCard(
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search container, company or port',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _status,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: ['All', ...kContainerStatuses]
                            .map((status) => DropdownMenuItem(value: status, child: Text(status)))
                            .toList(),
                        onChanged: (value) => setState(() => _status = value ?? 'All'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _sort,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Sort by'),
                        items: _sortOptions
                            .map((option) => DropdownMenuItem(value: option, child: Text(option)))
                            .toList(),
                        onChanged: (value) => setState(() => _sort = value ?? _sortOptions.first),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Text(
                '${containers.length} container${containers.length == 1 ? '' : 's'}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              if (_query.isNotEmpty || _status != 'All')
                TextButton(
                  onPressed: () => setState(() {
                    _query = '';
                    _status = 'All';
                  }),
                  child: const Text('Clear filters'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (containers.isEmpty)
            MuallimEmptyState(
              icon: Icons.inventory_2_outlined,
              title: state.containers.isEmpty ? 'No containers yet' : 'No containers match',
              message: state.containers.isEmpty
                  ? 'Create a shipping container and assign vehicles to track the journey from Japan to Ireland.'
                  : 'Adjust the search or status filter to see other containers.',
              actionLabel: state.containers.isEmpty ? 'Add container' : null,
              onAction: state.containers.isEmpty
                  ? () => context.push('${AppRoutes.trading}/containers/add')
                  : null,
            )
          else
            ...containers.map(
              (container) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _containerCard(state, container, baseCurrency),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _summary(
    String baseCurrency,
    double totalCost,
    int inTransit,
    int assignedVehicles,
  ) {
    final items = [
      ('Containers', '${ref.read(appStateProvider).containers.length}', AppColors.info),
      ('Total cost', AppFormatters.currency(totalCost, currency: baseCurrency), AppColors.primaryGold),
      ('In transit', '$inTransit', AppColors.warning),
      ('Assigned vehicles', '$assignedVehicles', AppColors.success),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 780 ? 4 : 2;
        const spacing = 10.0;
        final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: MuallimCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.$1,
                        style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: item.$3,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _containerCard(
    AppState state,
    ShippingContainer container,
    String baseCurrency,
  ) {
    final progress = containerProgress(container.status);
    final costBase = FinancialCalculator.containerCost(state, container);
    return MuallimCard(
      onTap: () => context.push('${AppRoutes.trading}/containers/${container.id}'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  container.containerNumber,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              MuallimStatusBadge(label: container.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            container.shippingCompany.isEmpty ? 'Shipping company not set' : container.shippingCompany,
            style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${container.departurePort} → ${container.destinationPort}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.secondaryText),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 20,
            runSpacing: 6,
            children: [
              _metric('Vehicles', '${container.vehicleIds.length}'),
              _metric('Departure', AppFormatters.date(container.departureDate)),
              _metric('ETA', AppFormatters.date(container.estimatedArrival)),
              _metric('Cost', AppFormatters.currency(costBase, currency: baseCurrency)),
              if (container.currency != baseCurrency)
                _metric(
                  'Original',
                  AppFormatters.currency(container.containerCost, currency: container.currency),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppColors.elevatedCard,
              color: progress >= 1 ? AppColors.success : AppColors.primaryGold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${(progress * 100).round()}% of journey',
            style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label ', style: const TextStyle(color: AppColors.mutedText, fontSize: 11)),
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
