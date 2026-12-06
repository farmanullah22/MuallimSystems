import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routing/app_router.dart';
import '../../core/utils/responsive.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  int get _index {
    if (location.startsWith(AppRoutes.personal)) return 1;
    if (location.startsWith(AppRoutes.system)) return 2;
    if (location.startsWith(AppRoutes.trading)) return 3;
    if (location.startsWith(AppRoutes.more)) return 4;
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(AppRoutes.home);
      case 1:
        context.go(AppRoutes.personal);
      case 2:
        context.go(AppRoutes.system);
      case 3:
        context.go(AppRoutes.trading);
      case 4:
        context.go(AppRoutes.more);
    }
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Are you sure you want to sign out of Muallim Group?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sign out', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AppBreakpoints.desktop) {
          return _desktop(context);
        }
        if (constraints.maxWidth >= AppBreakpoints.tablet) {
          return _tablet(context);
        }
        return _mobile(context);
      },
    );
  }

  Widget _desktop(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: Row(
        children: [
          _Sidebar(
            index: _index,
            onTap: (i) => _onTap(context, i),
            onLogout: () => _logout(context),
          ),
          Expanded(child: _ContentFrame(child: child)),
        ],
      ),
    );
  }

  Widget _tablet(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: Row(
        children: [
          Container(
            decoration: const BoxDecoration(gradient: AppColors.sidebarGradient),
            child: SafeArea(
              right: false,
              child: NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: (i) => _onTap(context, i),
                labelType: NavigationRailLabelType.none,
                minWidth: 84,
                groupAlignment: -0.7,
                leading: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: _BrandMark(size: 38),
                ),
                destinations: [
                  for (final item in _navItems)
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
                    onPressed: () => _logout(context),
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

  Widget _mobile(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: child,
      bottomNavigationBar: _MobileNav(
        index: _index,
        onTap: (i) => _onTap(context, i),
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

const _navItems = <_NavItem>[
  _NavItem(icon: Icons.space_dashboard_outlined, activeIcon: Icons.space_dashboard_rounded, label: 'Overview', route: AppRoutes.home),
  _NavItem(icon: Icons.account_balance_wallet_outlined, activeIcon: Icons.account_balance_wallet_rounded, label: 'Personal', route: AppRoutes.personal),
  _NavItem(icon: Icons.business_center_outlined, activeIcon: Icons.business_center_rounded, label: 'System', route: AppRoutes.system),
  _NavItem(icon: Icons.directions_car_outlined, activeIcon: Icons.directions_car_filled_rounded, label: 'Trading', route: AppRoutes.trading),
  _NavItem(icon: Icons.grid_view_outlined, activeIcon: Icons.grid_view_rounded, label: 'More', route: AppRoutes.more),
];

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.index, required this.onTap, required this.onLogout});

  final int index;
  final ValueChanged<int> onTap;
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
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 26, 24, 22),
              child: _SidebarBrand(),
            ),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.055)),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _NavLabel('Workspace'),
                    const SizedBox(height: 8),
                    for (var i = 0; i < 4; i++)
                      _SidebarNavItem(
                        item: _navItems[i],
                        selected: index == i,
                        onTap: () => onTap(i),
                      ),
                    const SizedBox(height: 22),
                    const _NavLabel('Account'),
                    const SizedBox(height: 8),
                    _SidebarNavItem(
                      item: _navItems[4],
                      selected: index == 4,
                      onTap: () => onTap(4),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: _SystemStatusCard(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
              child: _UserCard(onLogout: onLogout),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarBrand extends StatelessWidget {
  const _SidebarBrand();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _BrandMark(size: 42),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'MUALLIM GROUP',
              style: TextStyle(
                color: AppColors.onInk,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.1,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'BUSINESS SUITE',
              style: TextStyle(
                color: AppColors.onInkFaint,
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 2.2,
              ),
            ),
          ],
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
  const _SidebarNavItem({required this.item, required this.selected, required this.onTap});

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
              const Expanded(
                child: Text(
                  'All systems operational',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.onInkMuted, fontSize: 10.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Workspace synced just now',
            style: TextStyle(color: AppColors.onInkFaint, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.onLogout});

  final VoidCallback onLogout;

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
            child: const Center(
              child: Text('MO', style: TextStyle(color: Color(0xFF171104), fontWeight: FontWeight.w800, fontSize: 11)),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Muallim Owner',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.onInk, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 2),
                Text(
                  'Owner workspace',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.onInkFaint, fontSize: 9.5),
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
  const _MobileNav({required this.index, required this.onTap});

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
              for (var i = 0; i < _navItems.length; i++)
                Expanded(
                  child: _MobileNavItem(
                    item: _navItems[i],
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
  const _MobileNavItem({required this.item, required this.selected, required this.onTap});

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
