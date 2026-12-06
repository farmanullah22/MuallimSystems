import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class BackupRestoreScreen extends StatelessWidget { const BackupRestoreScreen({super.key}); @override Widget build(BuildContext context){ return Scaffold(appBar: AppBar(title: const Text('Backup & Restore')), body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children:[MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[const Text('Protect your business data with secure backups.', style: TextStyle(color: AppColors.secondaryText)), const SizedBox(height:16), MuallimGoldButton(label:'Create Backup', onPressed: ()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup created (mock).')))), const SizedBox(height:12), OutlinedButton(onPressed: ()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Restore flow started (mock).'))), child: const Text('Restore Backup'))]))])); }}
