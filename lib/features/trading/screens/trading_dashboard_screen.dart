import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_shadows.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';
import '../../../shared/widgets/muallim_status_badge.dart';
import '../../../shared/widgets/premium_action_tile.dart';
import '../../../shared/widgets/premium_hero_card.dart';
import '../../../shared/widgets/premium_page_header.dart';
import '../../../shared/widgets/premium_stat_card.dart';

class TradingDashboardScreen extends ConsumerWidget {
  const TradingDashboardScreen({super.key});

  static const _statusColors = {
    'in transit': AppColors.warning,
    'arrived': AppColors.info,
    'sold': AppColors.success,
    'port': AppColors.primaryGold,
  };

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    for (final entry in _statusColors.entries) {
      if (s.contains(entry.key)) return entry.value;
    }
    return AppColors.secondaryText;
  }

  double _statusProgress(String status) {
    final s = status.toLowerCase();
    if (s.contains('delivered')) return 1.0;
    if (s.contains('arrived')) return 0.85;
    if (s.contains('transit')) return 0.55;
    if (s.contains('port')) return 0.15;
    return 0.15;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final vehicles = state.vehicles;
    final containers = state.containers;
    final investment = vehicles.fold(0.0, (s, v) => s + v.totalCost);
    final shipping = containers.fold(0.0, (s, c) => s + c.containerCost);
    final profit = vehicles.where((v) => v.isSold).fold(0.0, (s, v) => s + (v.profit ?? 0));
    final inTransit = vehicles.where((v) => v.status.toLowerCase().contains('transit')).length;
    final activeContainers = containers.where((c) => !c.status.toLowerCase().contains('delivered')).length;

    return Container(
      decoration: const BoxDecoration(gradient: AppColors.backgroundSheen),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1020;
            final gutter = constraints.maxWidth >= 760 ? 28.0 : 20.0;

            return ListView(
              padding: EdgeInsets.fromLTRB(gutter, 24, gutter, 32),
              children: [
                PremiumPageHeader(
                  eyebrow: 'Global trading',
                  title: 'Trading command center',
                  subtitle: 'Vehicle inventory, international shipments and realized profitability',
                  avatarText: 'MT',
                  onProfileTap: () => context.push('${AppRoutes.more}/profile'),
                  onNotificationsTap: () => context.push('/notifications'),
                  actions: [
                    _GoldPill(
                      label: 'Add vehicle',
                      icon: Icons.add_rounded,
                      onTap: () => context.push('${AppRoutes.trading}/cars/add'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                PremiumHeroCard(
                  label: 'Realized profit',
                  value: AppFormatters.currency(profit),
                  badge: 'Live',
                  caption: 'Sold vehicles  ·  Japan → Ireland operations',
                  icon: Icons.trending_up_rounded,
                  footer: [
                    PremiumHeroMetric(
                      label: 'Total investment',
                      value: AppFormatters.compactCurrency(investment),
                      accent: AppColors.brightGold,
                      icon: Icons.account_balance_wallet_rounded,
                    ),
                    PremiumHeroMetric(
                      label: 'Container costs',
                      value: AppFormatters.compactCurrency(shipping),
                      accent: const Color(0xFF9FC4EA),
                      icon: Icons.local_shipping_rounded,
                    ),
                    PremiumHeroMetric(
                      label: 'Vehicles in transit',
                      value: '$inTransit',
                      accent: const Color(0xFFF3CE8B),
                      icon: Icons.directions_car_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _statGrid(
                  total: vehicles.length,
                  inTransit: inTransit,
                  containers: containers.length,
                  profit: profit,
                ),
                const SizedBox(height: 28),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MuallimSectionHeader(
                              title: 'Shipments',
                              subtitle: '$activeContainers active container${activeContainers == 1 ? '' : 's'} on the water',
                              action: 'All containers',
                              onAction: () => context.push('${AppRoutes.trading}/containers'),
                            ),
                            const SizedBox(height: 14),
                            ...containers.map((c) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _containerCard(context, c, vehicles),
                                )),
                            const SizedBox(height: 16),
                            MuallimSectionHeader(
                              title: 'Vehicle inventory',
                              subtitle: '${vehicles.length} vehicles across all stages',
                              action: 'View all',
                              onAction: () => context.push('${AppRoutes.trading}/cars'),
                            ),
                            const SizedBox(height: 14),
                            ...vehicles.map((v) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _vehicleTile(context, v),
                                )),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      SizedBox(
                        width: 360,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const MuallimSectionHeader(title: 'Quick access', subtitle: 'Trading tools'),
                            const SizedBox(height: 14),
                            _quickAccess(context),
                            const SizedBox(height: 28),
                            MuallimSectionHeader(
                              title: 'Fleet mix',
                              action: 'Reports',
                              onAction: () => context.push('${AppRoutes.trading}/reports'),
                            ),
                            const SizedBox(height: 14),
                            _fleetMix(vehicles),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  MuallimSectionHeader(
                    title: 'Quick access',
                    subtitle: 'Trading tools',
                    action: 'Inventory',
                    onAction: () => context.push('${AppRoutes.trading}/cars'),
                  ),
                  const SizedBox(height: 14),
                  _quickAccess(context),
                  const SizedBox(height: 28),
                  MuallimSectionHeader(
                    title: 'Shipments',
                    subtitle: '$activeContainers active container${activeContainers == 1 ? '' : 's'} on the water',
                    action: 'All containers',
                    onAction: () => context.push('${AppRoutes.trading}/containers'),
                  ),
                  const SizedBox(height: 14),
                  ...containers.map((c) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _containerCard(context, c, vehicles),
                      )),
                  const SizedBox(height: 16),
                  MuallimSectionHeader(
                    title: 'Vehicle inventory',
                    subtitle: '${vehicles.length} vehicles across all stages',
                    action: 'View all',
                    onAction: () => context.push('${AppRoutes.trading}/cars'),
                  ),
                  const SizedBox(height: 14),
                  ...vehicles.map((v) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _vehicleTile(context, v),
                      )),
                  const SizedBox(height: 18),
                  MuallimSectionHeader(
                    title: 'Fleet mix',
                    action: 'Reports',
                    onAction: () => context.push('${AppRoutes.trading}/reports'),
                  ),
                  const SizedBox(height: 14),
                  _fleetMix(vehicles),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _statGrid({required int total, required int inTransit, required int containers, required double profit}) {
    final cards = [
      PremiumStatCard(
        label: 'Total vehicles',
        value: '$total',
        icon: Icons.directions_car_outlined,
        accent: AppColors.info,
        trend: 'Fleet',
        caption: 'Across every stage',
      ),
      PremiumStatCard(
        label: 'In transit',
        value: '$inTransit',
        icon: Icons.local_shipping_outlined,
        accent: AppColors.warning,
        trend: 'On water',
        caption: 'Bound for Ireland',
      ),
      PremiumStatCard(
        label: 'Containers',
        value: '$containers',
        icon: Icons.inventory_2_outlined,
        accent: AppColors.secondaryGold,
        trend: 'Managed',
        caption: 'Shipping this quarter',
      ),
      PremiumStatCard(
        label: 'Realized profit',
        value: AppFormatters.compactCurrency(profit),
        icon: Icons.trending_up_rounded,
        accent: AppColors.success,
        trend: '12.6%',
        caption: 'From sold vehicles',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 860 ? 4 : 2;
        const spacing = 12.0;
        final width = (constraints.maxWidth - (spacing * (columns - 1))) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [for (final card in cards) SizedBox(width: width, child: card)],
        );
      },
    );
  }

  Widget _containerCard(BuildContext context, ShippingContainer c, List<Vehicle> vehicles) {
    final accent = _statusColor(c.status);
    final progress = _statusProgress(c.status);
    final carCount = c.vehicleIds.length;

    return MuallimCard(
      onTap: () => context.push('${AppRoutes.trading}/containers/${c.id}'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: accent.withValues(alpha: 0.16)),
                ),
                child: Icon(Icons.local_shipping_outlined, color: accent, size: 20),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.containerNumber, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, letterSpacing: -0.2)),
                    const SizedBox(height: 3),
                    Text('${c.shippingCompany}  ·  $carCount vehicle${carCount == 1 ? '' : 's'}', style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5)),
                  ],
                ),
              ),
              MuallimStatusBadge(label: c.status),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.departurePort,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryText),
                    ),
                    const SizedBox(height: 3),
                    Text(AppFormatters.shortDate(c.departureDate), style: const TextStyle(color: AppColors.mutedText, fontSize: 10.5)),
                  ],
                ),
              ),
              Container(
                width: 34,
                height: 34,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderSoft),
                ),
                child: const Icon(Icons.flight_takeoff_rounded, size: 15, color: AppColors.deepGold),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      c.destinationPort,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryText),
                    ),
                    const SizedBox(height: 3),
                    Text('ETA ${AppFormatters.shortDate(c.estimatedArrival)}', style: const TextStyle(color: AppColors.mutedText, fontSize: 10.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Container(height: 8, color: AppColors.elevatedCard),
                FractionallySizedBox(
                  widthFactor: progress,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      gradient: progress >= 1
                          ? const LinearGradient(colors: [Color(0xFF7FD6B2), AppColors.success])
                          : const LinearGradient(colors: [AppColors.lightGold, AppColors.primaryGold, AppColors.secondaryGold]),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Text(
                '${(progress * 100).round()}% of journey',
                style: const TextStyle(color: AppColors.secondaryText, fontSize: 10.5, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                AppFormatters.currency(c.containerCost, currency: c.currency),
                style: const TextStyle(color: AppColors.primaryText, fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _vehicleTile(BuildContext context, Vehicle v) {
    final sold = v.isSold;
    final profit = v.profit;

    return MuallimCard(
      onTap: () => context.push('${AppRoutes.trading}/cars/${v.id}'),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: SizedBox(
              width: 84,
              height: 68,
              child: v.imageUrl == null
                  ? Container(
                      color: AppColors.elevatedCard,
                      child: const Icon(Icons.directions_car_rounded, color: AppColors.mutedText),
                    )
                  : Image.network(
                      v.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: AppColors.elevatedCard,
                        child: const Icon(Icons.directions_car_rounded, color: AppColors.mutedText),
                      ),
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          color: AppColors.elevatedCard,
                          child: const Center(
                            child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryGold)),
                          ),
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        v.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, letterSpacing: -0.2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    MuallimStatusBadge(label: v.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${v.chassisNumber}  ·  ${v.containerNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 10.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _microMetric('Invested', AppFormatters.compactCurrency(v.totalCost)),
                    _microMetric(
                      sold ? 'Profit' : 'Expected',
                      sold && profit != null ? AppFormatters.compactCurrency(profit) : '—',
                      color: sold && profit != null ? AppColors.success : AppColors.mutedText,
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

  Widget _microMetric(String label, String value, {Color? color}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label ', style: const TextStyle(color: AppColors.mutedText, fontSize: 10.5)),
        Text(value, style: TextStyle(color: color ?? AppColors.primaryText, fontSize: 11, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _quickAccess(BuildContext context) {
    return Column(
      children: [
        PremiumActionTile(
          title: 'Vehicle inventory',
          subtitle: 'Every car and its stage',
          icon: Icons.directions_car_outlined,
          accent: AppColors.info,
          onTap: () => context.push('${AppRoutes.trading}/cars'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Containers',
          subtitle: 'Shipments and tracking',
          icon: Icons.inventory_2_outlined,
          accent: AppColors.primaryGold,
          onTap: () => context.push('${AppRoutes.trading}/containers'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Trading reports',
          subtitle: 'Profit and cost analysis',
          icon: Icons.bar_chart_rounded,
          accent: AppColors.success,
          onTap: () => context.push('${AppRoutes.trading}/reports'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Add vehicle',
          subtitle: 'Register a new purchase',
          icon: Icons.add_circle_outline_rounded,
          accent: AppColors.secondaryGold,
          onTap: () => context.push('${AppRoutes.trading}/cars/add'),
        ),
        const SizedBox(height: 10),
        PremiumActionTile(
          title: 'Add container',
          subtitle: 'Create a shipment',
          icon: Icons.add_box_outlined,
          accent: AppColors.warning,
          onTap: () => context.push('${AppRoutes.trading}/containers/add'),
        ),
      ],
    );
  }

  Widget _fleetMix(List<Vehicle> vehicles) {
    final groups = <String, int>{};
    for (final v in vehicles) {
      groups[v.status] = (groups[v.status] ?? 0) + 1;
    }
    final total = vehicles.isEmpty ? 1 : vehicles.length;
    final entries = groups.entries.toList();

    return MuallimCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Inventory by stage',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.secondaryText),
                ),
              ),
              Text(
                '${vehicles.length} total',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primaryText),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                for (final e in entries)
                  Expanded(
                    flex: ((e.value / total) * 100).round().clamp(1, 100).toInt(),
                    child: Container(height: 10, color: _statusColor(e.key)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (final e in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: _statusColor(e.key), borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      e.key,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                  Text(
                    '${e.value}',
                    style: const TextStyle(color: AppColors.primaryText, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 34,
                    child: Text(
                      '${((e.value / total) * 100).round()}%',
                      textAlign: TextAlign.right,
                      style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GoldPill extends StatelessWidget {
  const _GoldPill({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            gradient: AppColors.goldGradient,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppShadows.goldGlow(alpha: 0.20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: const Color(0xFF171104)),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: Color(0xFF171104), fontSize: 12.5, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
