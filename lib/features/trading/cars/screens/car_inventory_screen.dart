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

class CarInventoryScreen extends ConsumerStatefulWidget {
  const CarInventoryScreen({super.key});
  @override
  ConsumerState<CarInventoryScreen> createState() => _CarInventoryScreenState();
}

class _CarInventoryScreenState extends ConsumerState<CarInventoryScreen> {
  String _query = '';
  String _status = 'All';
  String _sort = 'Newest first';

  static const _sortOptions = [
    'Newest first',
    'Oldest first',
    'Cost (high to low)',
    'Cost (low to high)',
    'Make A-Z',
  ];

  List<Vehicle> _filtered(List<Vehicle> vehicles) {
    final query = _query.trim().toLowerCase();
    final list = vehicles.where((vehicle) {
      final matchesStatus = _status == 'All' || vehicle.status == _status;
      if (!matchesStatus) return false;
      if (query.isEmpty) return true;
      return vehicle.title.toLowerCase().contains(query) ||
          vehicle.chassisNumber.toLowerCase().contains(query) ||
          vehicle.containerNumber.toLowerCase().contains(query) ||
          vehicle.buyerName.toLowerCase().contains(query);
    }).toList();

    switch (_sort) {
      case 'Oldest first':
        list.sort((a, b) => a.purchaseDate.compareTo(b.purchaseDate));
        break;
      case 'Cost (high to low)':
        list.sort(
          (a, b) => FinancialCalculator.vehicleCost(ref.read(appStateProvider), b)
              .compareTo(FinancialCalculator.vehicleCost(ref.read(appStateProvider), a)),
        );
        break;
      case 'Cost (low to high)':
        list.sort(
          (a, b) => FinancialCalculator.vehicleCost(ref.read(appStateProvider), a)
              .compareTo(FinancialCalculator.vehicleCost(ref.read(appStateProvider), b)),
        );
        break;
      case 'Make A-Z':
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      default:
        list.sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final baseCurrency = state.settings.baseCurrency;
    final vehicles = _filtered(state.vehicles);

    final unsold = state.vehicles.where((vehicle) => !vehicle.isSold);
    final sold = state.vehicles.where((vehicle) => vehicle.isSold);
    final inventoryCost = unsold.fold<double>(
      0,
      (sum, vehicle) => sum + FinancialCalculator.vehicleCost(state, vehicle),
    );
    final soldRevenue = sold.fold<double>(
      0,
      (sum, vehicle) => sum + FinancialCalculator.vehicleSale(state, vehicle),
    );
    final realizedProfit = sold.fold<double>(
      0,
      (sum, vehicle) => sum + FinancialCalculator.vehicleProfit(state, vehicle),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Car Inventory'),
        actions: [
          IconButton(
            tooltip: 'Add vehicle',
            onPressed: () => context.push('${AppRoutes.trading}/cars/add'),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          _summary(baseCurrency, inventoryCost, soldRevenue, realizedProfit),
          const SizedBox(height: AppSpacing.lg),
          MuallimCard(
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search make, model, chassis, container or buyer',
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
                        items: ['All', ...kVehicleStatuses]
                            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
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
                            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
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
                '${vehicles.length} vehicle${vehicles.length == 1 ? '' : 's'}',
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
          if (vehicles.isEmpty)
            MuallimEmptyState(
              icon: Icons.directions_car_outlined,
              title: state.vehicles.isEmpty ? 'No vehicles yet' : 'No vehicles match',
              message: state.vehicles.isEmpty
                  ? 'Register your first vehicle to start tracking costs, shipments and profit.'
                  : 'Adjust the search or status filter to see other vehicles.',
              actionLabel: state.vehicles.isEmpty ? 'Add vehicle' : null,
              onAction: state.vehicles.isEmpty
                  ? () => context.push('${AppRoutes.trading}/cars/add')
                  : null,
            )
          else
            ...vehicles.map((vehicle) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: _vehicleCard(state, vehicle, baseCurrency),
                )),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _summary(
    String baseCurrency,
    double inventoryCost,
    double soldRevenue,
    double realizedProfit,
  ) {
    final items = [
      ('Vehicles', '${ref.read(appStateProvider).vehicles.length}', AppColors.info),
      ('Inventory cost', AppFormatters.currency(inventoryCost, currency: baseCurrency), AppColors.primaryGold),
      ('Sold revenue', AppFormatters.currency(soldRevenue, currency: baseCurrency), AppColors.success),
      ('Realized profit', AppFormatters.currency(realizedProfit, currency: baseCurrency), AppColors.success),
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

  Widget _vehicleCard(AppState state, Vehicle vehicle, String baseCurrency) {
    final cost = FinancialCalculator.vehicleCost(state, vehicle);
    final sale = FinancialCalculator.vehicleSale(state, vehicle);
    return MuallimCard(
      onTap: () => context.push('${AppRoutes.trading}/cars/${vehicle.id}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VehiclePhoto(
            vehicle: vehicle,
            documents: state.documents,
            width: 92,
            height: 82,
            borderRadius: 14,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        vehicle.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                    const SizedBox(width: 8),
                    MuallimStatusBadge(label: vehicle.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Chassis ${vehicle.chassisNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                ),
                Text(
                  vehicle.containerNumber.isEmpty
                      ? 'No container assigned'
                      : 'Container ${vehicle.containerNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    _metric('Cost', AppFormatters.currency(cost, currency: baseCurrency)),
                    if (vehicle.sellingPrice != null)
                      _metric(
                        'Sale',
                        AppFormatters.currency(sale, currency: baseCurrency),
                        color: AppColors.success,
                      ),
                    if (vehicle.isSold)
                      _metric(
                        'Profit',
                        AppFormatters.currency(
                          FinancialCalculator.vehicleProfit(state, vehicle),
                          currency: baseCurrency,
                        ),
                        color: AppColors.success,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, {Color? color}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label ', style: const TextStyle(color: AppColors.mutedText, fontSize: 11)),
        Text(
          value,
          style: TextStyle(
            color: color ?? AppColors.primaryText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
