import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/file_saver.dart';
import '../../../data/mock/app_state.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
  bool _busy = false;

  String _stamp() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}';
  }

  Future<void> _exportBackup() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final json = await ref.read(appStateProvider.notifier).exportBackupJson();
      final bytes = Uint8List.fromList(utf8.encode(json));
      final name = 'muallim_group_backup_${_stamp()}.json';
      final saved = await saveBytesToDevice(fileName: name, bytes: bytes);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(saved ? 'Backup saved as $name.' : 'Backup export cancelled.'),
          backgroundColor: saved ? AppColors.success : AppColors.warning,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not export backup: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Could not read the selected file bytes.'), backgroundColor: AppColors.error),
        );
        return;
      }

      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Restore backup'),
          content: Text(
            'Restore "${file.name}"? This will replace the current local workspace data (transactions, employees, payroll, vehicles, containers, documents, settings, etc.) with the backup contents. This cannot be undone.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Restore and replace'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      setState(() => _busy = true);
      final content = utf8.decode(bytes, allowMalformed: false);
      await ref.read(appStateProvider.notifier).restoreBackupJson(content);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Backup restored successfully.'), backgroundColor: AppColors.success),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Restore failed: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetBusinessData() async {
    final controller = TextEditingController();
    bool submitting = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Reset business data'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'This clears local business data (transactions, employees, payroll, vehicles, containers, documents, notifications, audit logs, rates, etc.) and keeps the workspace setup. Your owner account login is not deleted. This cannot be undone.',
                    style: TextStyle(fontSize: 13, height: 1.45),
                  ),
                  const SizedBox(height: 14),
                  const Text('Type RESET to confirm.', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'Type RESET'),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: submitting ? null : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                  onPressed: submitting || controller.text.trim() != 'RESET'
                      ? null
                      : () async {
                          setDialogState(() => submitting = true);
                          Navigator.pop(dialogContext, true);
                        },
                  child: const Text('Reset data'),
                ),
              ],
            );
          },
        );
      },
    );
    final typed = controller.text.trim();
    controller.dispose();
    if (confirmed != true || typed != 'RESET') return;
    if (!mounted) return;

    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(appStateProvider.notifier).resetBusinessData();
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Business data has been reset.'), backgroundColor: AppColors.success),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Reset failed: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Local backup', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text(
                  'Export a JSON backup of your local workspace data to a file you choose. Restore replaces current local data with the selected backup file.',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.45),
                ),
                const SizedBox(height: 14),
                _StatLine(label: 'Transactions', value: '${state.personalTransactions.length + state.companyTransactions.length}'),
                _StatLine(label: 'Employees', value: '${state.employees.length}'),
                _StatLine(label: 'Documents', value: '${state.documents.length}'),
                _StatLine(label: 'Vehicles / containers', value: '${state.vehicles.length} / ${state.containers.length}'),
                const SizedBox(height: 16),
                MuallimGoldButton(
                  label: _busy ? 'Please wait...' : 'Create backup (JSON)',
                  onPressed: _busy ? null : _exportBackup,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _restoreBackup,
                    icon: const Icon(Icons.restore_rounded, size: 18),
                    label: const Text('Restore backup from file'),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Backups are stored only where you save them. There is no cloud backup.',
                  style: TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MuallimCard(
            borderColor: AppColors.error.withValues(alpha: 0.2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Reset business data', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.error)),
                const SizedBox(height: 6),
                const Text(
                  'Use this only when you want to start business records fresh on this device. It keeps the owner account but removes local business records.',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.45),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _resetBusinessData,
                    icon: const Icon(Icons.delete_forever_rounded, size: 18, color: AppColors.error),
                    label: const Text('Reset business data', style: TextStyle(color: AppColors.error)),
                    style: OutlinedButton.styleFrom(side: BorderSide(color: AppColors.error.withValues(alpha: 0.35))),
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

class _StatLine extends StatelessWidget {
  const _StatLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.mutedText, fontSize: 12.5))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
        ],
      ),
    );
  }
}
