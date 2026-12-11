import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../shared/widgets/muallim_card.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(appStateProvider).notifications;
    final notifications = [...all]..sort((a, b) => b.date.compareTo(a.date));
    final unread = notifications.where((n) => !n.read).length;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundSheen),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final compact = constraints.maxWidth < 520;
                        final heading = Row(
                          children: [
                            if (canPop) ...[
                              _RoundButton(
                                icon: Icons.arrow_back_rounded,
                                onTap: () => context.pop(),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Notifications',
                                    style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -0.8, color: AppColors.primaryText),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    unread == 0 ? 'You are all caught up' : '$unread unread update${unread == 1 ? '' : 's'} across your workspace',
                                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 12.5),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );

                        final actions = Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _MarkAllPill(
                              enabled: unread > 0,
                              onTap: () => ref.read(appStateProvider.notifier).markAllNotificationsRead(),
                            ),
                            _ClearPill(
                              enabled: notifications.isNotEmpty,
                              onTap: () => _confirmClear(context, ref),
                            ),
                          ],
                        );

                        return compact
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  heading,
                                  const SizedBox(height: 12),
                                  Padding(
                                    padding: EdgeInsets.only(left: canPop ? 54 : 0),
                                    child: actions,
                                  ),
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: heading),
                                  const SizedBox(width: 10),
                                  actions,
                                ],
                              );
                      },
                    ),
                  ),
                  Expanded(
                    child: notifications.isEmpty
                        ? _empty()
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                            itemCount: notifications.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (context, i) {
                              final n = notifications[i];
                              final meta = _metaFor(n.title, n.message);
                              final isToday = DateUtils.isSameDay(n.date, DateTime.now());
                              return MuallimCard(
                                onTap: () => context.push(meta.route),
                                padding: const EdgeInsets.all(16),
                                borderColor: n.read ? AppColors.borderSoft : AppColors.primaryGold.withValues(alpha: 0.30),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: meta.accent.withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(13),
                                        border: Border.all(color: meta.accent.withValues(alpha: 0.16)),
                                      ),
                                      child: Icon(meta.icon, color: meta.accent, size: 20),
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
                                                  n.title,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontWeight: n.read ? FontWeight.w600 : FontWeight.w700,
                                                    fontSize: 14,
                                                    color: AppColors.primaryText,
                                                  ),
                                                ),
                                              ),
                                              if (!n.read) ...[
                                                const SizedBox(width: 8),
                                                Container(
                                                  width: 7,
                                                  height: 7,
                                                  decoration: const BoxDecoration(
                                                    color: AppColors.primaryGold,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            n.message,
                                            style: const TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.45),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Text(
                                                isToday ? AppFormatters.time(n.date) : AppFormatters.date(n.date),
                                                style: const TextStyle(color: AppColors.mutedText, fontSize: 10.5, fontWeight: FontWeight.w500),
                                              ),
                                              const SizedBox(width: 6),
                                              const Text('•', style: TextStyle(color: AppColors.faintText, fontSize: 10.5)),
                                              const SizedBox(width: 6),
                                              Text(
                                                meta.label,
                                                style: const TextStyle(color: AppColors.mutedText, fontSize: 10.5, fontWeight: FontWeight.w500),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Padding(
                                      padding: EdgeInsets.only(top: 10),
                                      child: Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.mutedText),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear notifications'),
        content: const Text('Remove all local notifications from this device? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(appStateProvider.notifier).clearNotifications();
  }

  _NotificationMeta _metaFor(String title, String message) {
    final text = '$title $message'.toLowerCase();
    if (text.contains('payroll')) {
      return const _NotificationMeta(
        icon: Icons.payments_outlined,
        accent: AppColors.primaryGold,
        label: 'Payroll',
        route: '/system/payroll',
      );
    }
    if (text.contains('container') || text.contains('shipping')) {
      return const _NotificationMeta(
        icon: Icons.local_shipping_outlined,
        accent: AppColors.info,
        label: 'Shipments',
        route: '/trading/containers',
      );
    }
    if (text.contains('vehicle') || text.contains('car')) {
      return const _NotificationMeta(
        icon: Icons.directions_car_outlined,
        accent: AppColors.success,
        label: 'Trading',
        route: '/trading/cars',
      );
    }
    return const _NotificationMeta(
      icon: Icons.notifications_none_rounded,
      accent: AppColors.secondaryGold,
      label: 'Workspace',
      route: AppRoutes.home,
    );
  }

  Widget _empty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.softGoldBackground,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.20)),
              ),
              child: const Icon(Icons.notifications_none_rounded, size: 30, color: AppColors.deepGold),
            ),
            const SizedBox(height: 18),
            const Text('No notifications yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primaryText)),
            const SizedBox(height: 6),
            const Text(
              'Updates about payroll, shipments and inventory will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryText, fontSize: 13, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationMeta {
  const _NotificationMeta({required this.icon, required this.accent, required this.label, required this.route});

  final IconData icon;
  final Color accent;
  final String label;
  final String route;
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardBackground,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.borderSoft),
          ),
          child: Icon(icon, size: 19, color: AppColors.primaryText),
        ),
      ),
    );
  }
}

class _MarkAllPill extends StatelessWidget {
  const _MarkAllPill({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: enabled ? AppColors.softGoldBackground : AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: enabled ? AppColors.primaryGold.withValues(alpha: 0.28) : AppColors.borderSoft),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.done_all_rounded,
                size: 15,
                color: enabled ? AppColors.deepGold : AppColors.mutedText,
              ),
              const SizedBox(width: 5),
              Text(
                'Mark all read',
                style: TextStyle(
                  color: enabled ? AppColors.deepGold : AppColors.mutedText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClearPill extends StatelessWidget {
  const _ClearPill({required this.enabled, required this.onTap});
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: enabled ? AppColors.errorSoft : AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: enabled ? AppColors.error.withValues(alpha: 0.28) : AppColors.borderSoft),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.delete_sweep_outlined, size: 15, color: enabled ? AppColors.error : AppColors.mutedText),
              const SizedBox(width: 5),
              Text(
                'Clear',
                style: TextStyle(color: enabled ? AppColors.error : AppColors.mutedText, fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
