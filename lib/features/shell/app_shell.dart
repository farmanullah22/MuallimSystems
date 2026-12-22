import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/routing/app_router.dart';
import '../../core/utils/responsive.dart';
import '../../data/auth/auth_notifier.dart';
import '../../data/models/auth_models.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  List<_NavItem> _itemsFor(WorkspacePortal portal) {
    return switch (portal) {
      WorkspacePortal.personal => const [
          _NavItem(
            icon: Icons.account_balance_wallet_outlined,
            activeIcon: Icons.account_balance_wallet_rounded,
            label: 'Personal',
            route: AppRoutes.personal,
          ),
          _NavItem(
            icon: Icons.history_outlined,
            activeIcon: Icons.history_rounded,
            label: 'Transactions',
            route: '${AppRoutes.personal}/history',
          ),
          _NavItem(
            icon: Icons.category_outlined,
            activeIcon: Icons.category_rounded,
            label: 'Categories',
            route: '${AppRoutes.personal}/categories',
          ),
          _NavItem(
            icon: Icons.pie_chart_outline_rounded,
            activeIcon: Icons.pie_chart_rounded,
            label: 'Budgets',
            route: '${AppRoutes.personal}/budget',
          ),
          _NavItem(
            icon: Icons.grid_view_outlined,
            activeIcon: Icons.grid_view_rounded,
            label: 'Settings',
            route: AppRoutes.more,
          ),
        ],
      WorkspacePortal.systems => const [
          _NavItem(
            icon: Icons.business_center_outlined,
            activeIcon: Icons.business_center_rounded,
            label: 'Systems',
            route: AppRoutes.system,
          ),
          _NavItem(
            icon: Icons.people_outline_rounded,
            activeIcon: Icons.people_rounded,
            label: 'Employees',
            route: '${AppRoutes.system}/employees',
          ),
          _NavItem(
            icon: Icons.payments_outlined,
            activeIcon: Icons.payments_rounded,
            label: 'Payroll',
            route: '${AppRoutes.system}/payroll',
          ),
          _NavItem(
            icon: Icons.folder_outlined,
            activeIcon: Icons.folder_rounded,
            label: 'Documents',
            route: '${AppRoutes.system}/documents',
          ),
          _NavItem(
            icon: Icons.grid_view_outlined,
            activeIcon: Icons.grid_view_rounded,
            label: 'Settings',
            route: AppRoutes.more,
          ),
        ],
      WorkspacePortal.trading => const [
          _NavItem(
            icon: Icons.directions_car_outlined,
            activeIcon: Icons.directions_car_filled_rounded,
            label: 'Trading',
            route: AppRoutes.trading,
          ),
          _NavItem(
            icon: Icons.local_shipping_outlined,
            activeIcon: Icons.local_shipping_rounded,
            label: 'Vehicles',
            route: '${AppRoutes.trading}/cars',
          ),
          _NavItem(
            icon: Icons.inventory_2_outlined,
            activeIcon: Icons.inventory_2_rounded,
            label: 'Containers',
            route: '${AppRoutes.trading}/containers',
          ),
          _NavItem(
            icon: Icons.bar_chart_outlined,
            activeIcon: Icons.bar_chart_rounded,
            label: 'Reports',
            route: '${AppRoutes.trading}/reports',
          ),
          _NavItem(
            icon: Icons.grid_view_outlined,
            activeIcon: Icons.grid_view_rounded,
            label: 'Settings',
            route: AppRoutes.more,
          ),
        ],
    };
  }

  int _selectedIndex(List<_NavItem> items) {
    // Prefer longest prefix match so sub-routes select their specific nav item.
    var bestIndex = 0;
    var bestLength = -1;
    for (var i = 0; i < items.length; i++) {
      final route = items[i].route;
      if (location == route || location.startsWith('$route/')) {
        if (route.length > bestLength) {
          bestLength = route.length;
          bestIndex = i;
        }
      }
    }
    return bestIndex;
  }

  void _onTap(BuildContext context, List<_NavItem> items, int index) {
    final route = items[index].route;
    if (route == AppRoutes.personal ||
        route == AppRoutes.system ||
        route == AppRoutes.trading ||
        route == AppRoutes.more ||
        route == AppRoutes.home) {
      context.go(route);
    } else {
      context.go(route);
    }
  }

  Future<void> _switchPortal(
    BuildContext context,
    WidgetRef ref,
    WorkspacePortal portal,
  ) async {
    await ref.read(authStateProvider.notifier).switchPortal(portal);
    if (context.mounted) {
      context.go(portal.route);
    }
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Are you sure you want to sign out of Muallim Group?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sign out', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(authStateProvider.notifier).signOut();
      if (context.mounted) context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final portal = auth.activePortal;
    final items = _itemsFor(portal);
    final selected = _selectedIndex(items);
    final ownerName = (auth.ownerName ?? '').trim().isEmpty
        ? 'Muallim Owner'
        : auth.ownerName!.trim();

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AppBreakpoints.desktop) {
          return _desktop(context, ref, portal, items, selected, ownerName);
        }
        if (constraints.maxWidth >= AppBreakpoints.tablet) {
          return _tablet(context, ref, portal, items, selected);
        }
        return _mobile(context, ref, portal, items, selected);
      },
    );
  }

  Widget _desktop(
    BuildContext context,
    WidgetRef ref,
    WorkspacePortal portal,
    List<_NavItem> items,
    int selected,
    String ownerName,
  ) {
    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: Row(
        children: [
          _Sidebar(
            portal: portal,
            items: items,
            index: selected,
            ownerName: ownerName,
            onTap: (i) => _onTap(context, items, i),
            onSwitchPortal: (p) => _switchPortal(context, ref, p),
            onOverview: () => context.go(AppRoutes.home),
            onLogout: () => _logout(context, ref),
          ),
          Expanded(child: _ContentFrame(child: child)),
        ],
      ),
    );
  }

  Widget _tablet(
    BuildContext context,
    WidgetRef ref,
    WorkspacePortal portal,
    List<_NavItem> items,
    int selected,
  ) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: Row(
        children: [
          Container(
            decoration: const BoxDecoration(gradient: AppColors.sidebarGradient),
            child: SafeArea(
              right: false,
              child: NavigationRail(
                selectedIndex: selected,
                onDestinationSelected: (i) => _onTap(context, items, i),
                labelType: NavigationRailLabelType.none,
                minWidth: 84,
                groupAlignment: -0.7,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: PopupMenuButton<WorkspacePortal>(
                    tooltip: 'Switch workspace (${portal.label})',
                    onSelected: (p) => _switchPortal(context, ref, p),
                    itemBuilder: (_) => [
                      for (final p in WorkspacePortal.values)
                        PopupMenuItem(
                          value: p,
                          child: Text(p.label),
                        ),
                    ],
                    child: const _BrandMark(size: 38),
                  ),
                ),
                destinations: [
                  for (final item in items)
                    NavigationRailDestination(
                      icon: Tooltip(message: item.label, child: Icon(item.icon)),
                      selectedIcon: Tooltip(message: item.label, child: Icon(item.activeIcon)),
                      label: Text(item.label),
                    ),
                ],
                trailing: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: IconButton(
                    tooltip: 'Sign out',
                    onPressed: () => _logout(context, ref),
                    icon: const Icon(Icons.logout_rounded, color: AppColors.onInkFaint, size: 20),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: _ContentFrame(child: child)),
        ],
      ),
    );
  }

  Widget _mobile(
    BuildContext context,
    WidgetRef ref,
    WorkspacePortal portal,
    List<_NavItem> items,
    int selected,
  ) {
    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.secondaryBackground,
              border: Border(bottom: BorderSide(color: AppColors.borderSoft)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    const _BrandMark(size: 30),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PopupMenuButton<WorkspacePortal>(
                        onSelected: (p) => _switchPortal(context, ref, p),
                        itemBuilder: (_) => [
                          for (final p in WorkspacePortal.values)
                            PopupMenuItem(value: p, child: Text(p.label)),
                        ],
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                portal.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.primaryText,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: AppColors.primaryGold,
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sign out',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _logout(context, ref),
                      icon: const Icon(
                        Icons.logout_rounded,
                        size: 18,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
      bottomNavigationBar: _MobileNav(
        items: items,
        index: selected,
        onTap: (i) => _onTap(context, items, i),
      ),
    );
  }
}

class _ContentFrame extends StatelessWidget {
  const _ContentFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primaryBackground,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppBreakpoints.maxContentWidth),
          child: child,
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String route;
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.portal,
    required this.items,
    required this.index,
    required this.ownerName,
    required this.onTap,
    required this.onSwitchPortal,
    required this.onOverview,
    required this.onLogout,
  });

  final WorkspacePortal portal;
  final List<_NavItem> items;
  final int index;
  final String ownerName;
  final ValueChanged<int> onTap;
  final ValueChanged<WorkspacePortal> onSwitchPortal;
  final VoidCallback onOverview;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 272,
      decoration: const BoxDecoration(
        gradient: AppColors.sidebarGradient,
        border: Border(right: BorderSide(color: AppColors.inkBorder)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
              child: _SidebarBrand(portalLabel: portal.label),
            ),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.055)),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _NavLabel(portal.label),
                    const SizedBox(height: 8),
                    for (var i = 0; i < items.length - 1; i++)
                      _SidebarNavItem(
                        item: items[i],
                        selected: index == i,
                        onTap: () => onTap(i),
                      ),
                    const SizedBox(height: 20),
                    const _NavLabel('Account & Switch'),
                    const SizedBox(height: 8),
                    _SidebarNavItem(
                      item: items.last,
                      selected: index == items.length - 1,
                      onTap: () => onTap(items.length - 1),
                    ),
                    const SizedBox(height: 6),
                    _SidebarActionButton(
                      icon: Icons.space_dashboard_outlined,
                      label: 'All Workspaces Overview',
                      onTap: onOverview,
                    ),
                    const SizedBox(height: 10),
                    _PortalSwitcherCard(
                      current: portal,
                      onChanged: onSwitchPortal,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: _SystemStatusCard(portalLabel: portal.label),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
              child: _UserCard(
                ownerName: ownerName,
                portalLabel: portal.label,
                onLogout: onLogout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PortalSwitcherCard extends StatelessWidget {
  const _PortalSwitcherCard({required this.current, required this.onChanged});

  final WorkspacePortal current;
  final ValueChanged<WorkspacePortal> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<WorkspacePortal>(
          value: current,
          isExpanded: true,
          dropdownColor: AppColors.elevatedCard,
          iconEnabledColor: AppColors.primaryGold,
          style: const TextStyle(
            color: AppColors.onInk,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
          items: WorkspacePortal.values
              .map(
                (p) => DropdownMenuItem(
                  value: p,
                  child: Text('Switch: ${p.label}'),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null && value != current) onChanged(value);
          },
        ),
      ),
    );
  }
}

class _SidebarActionButton extends StatelessWidget {
  const _SidebarActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.onInkFaint),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.onInkMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarBrand extends StatelessWidget {
  const _SidebarBrand({required this.portalLabel});

  final String portalLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _BrandMark(size: 42),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'MUALLIM GROUP',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.onInk,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                portalLabel.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.brightGold,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.8,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.size = 42});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.goldGradient,
        borderRadius: BorderRadius.circular(size * 0.30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGold.withValues(alpha: 0.30),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Text(
          'M',
          style: TextStyle(
            color: const Color(0xFF181204),
            fontSize: size * 0.46,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
      ),
    );
  }
}

class _NavLabel extends StatelessWidget {
  const _NavLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: AppColors.onInkFaint.withValues(alpha: 0.9),
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.0,
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              gradient: selected ? AppColors.goldGradient : null,
              borderRadius: BorderRadius.circular(14),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppColors.primaryGold.withValues(alpha: 0.20),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  selected ? item.activeIcon : item.icon,
                  size: 19,
                  color: selected ? const Color(0xFF171104) : AppColors.onInkFaint,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color: selected ? const Color(0xFF171104) : AppColors.onInkMuted,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(Icons.arrow_outward_rounded, size: 15, color: Color(0xFF171104)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SystemStatusCard extends StatelessWidget {
  const _SystemStatusCard({required this.portalLabel});

  final String portalLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: AppColors.success.withValues(alpha: 0.7), blurRadius: 7),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$portalLabel active',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.onInkMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Local vault persisted & ready',
            style: TextStyle(color: AppColors.onInkFaint, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.ownerName,
    required this.portalLabel,
    required this.onLogout,
  });

  final String ownerName;
  final String portalLabel;
  final VoidCallback onLogout;

  String get _initials {
    final parts = ownerName.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'MO';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.inkElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inkBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.lightGold, AppColors.primaryGold, AppColors.secondaryGold],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Center(
              child: Text(
                _initials,
                style: const TextStyle(
                  color: Color(0xFF171104),
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ownerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.onInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  portalLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.onInkFaint, fontSize: 9.5),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: onLogout,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.logout_rounded, size: 16, color: AppColors.onInkFaint),
          ),
        ],
      ),
    );
  }
}

class _MobileNav extends StatelessWidget {
  const _MobileNav({
    required this.items,
    required this.index,
    required this.onTap,
  });

  final List<_NavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        border: const Border(top: BorderSide(color: AppColors.borderSoft)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.40),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _MobileNavItem(
                    item: items[i],
                    selected: index == i,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileNavItem extends StatelessWidget {
  const _MobileNavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryGold.withValues(alpha: 0.11) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primaryGold.withValues(alpha: 0.18) : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? item.activeIcon : item.icon,
                size: 21,
                color: selected ? AppColors.brightGold : AppColors.mutedText,
              ),
              const SizedBox(height: 3),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.brightGold : AppColors.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
