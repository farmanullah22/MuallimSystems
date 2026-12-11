import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../data/mock/app_state.dart';
import '../../../shared/widgets/muallim_card.dart';

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  Future<void> _save(
    BuildContext context,
    WidgetRef ref, {
    bool? payrollReminders,
    bool? shipmentUpdates,
    bool? expenseAlerts,
    bool? weeklyReports,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final current = ref.read(appStateProvider).settings;
      await ref.read(appStateProvider.notifier).updateSettings(
            current.copyWith(
              payrollReminders: payrollReminders,
              shipmentUpdates: shipmentUpdates,
              expenseAlerts: expenseAlerts,
              weeklyReports: weeklyReports,
            ),
          );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save notification setting: $e'), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appStateProvider).settings;

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(
              children: [
                SwitchListTile(
                  value: settings.payrollReminders,
                  onChanged: (v) => _save(context, ref, payrollReminders: v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Payroll reminders'),
                  subtitle: const Text('Local reminder preference for payroll-related tasks.'),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: settings.shipmentUpdates,
                  onChanged: (v) => _save(context, ref, shipmentUpdates: v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Shipment updates'),
                  subtitle: const Text('Local preference for shipment/container status visibility.'),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: settings.expenseAlerts,
                  onChanged: (v) => _save(context, ref, expenseAlerts: v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Expense alerts'),
                  subtitle: const Text('Local preference for expense/budget alert visibility.'),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: settings.weeklyReports,
                  onChanged: (v) => _save(context, ref, weeklyReports: v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Weekly report summary'),
                  subtitle: const Text('Local preference flag for weekly summary reminders.'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.infoSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 16, color: AppColors.info),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'These are local preference flags stored on this device. Muallim Group does not send push notifications, emails, or SMS messages.',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 11.5, height: 1.45),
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
