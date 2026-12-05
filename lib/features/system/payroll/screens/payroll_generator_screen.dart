import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';
import '../../../../shared/widgets/muallim_section_header.dart';

class PayrollGeneratorScreen extends StatefulWidget {
  const PayrollGeneratorScreen({super.key});
  @override
  State<PayrollGeneratorScreen> createState() => _PayrollGeneratorScreenState();
}

class _PayrollGeneratorScreenState extends State<PayrollGeneratorScreen> {
  PlatformFile? _file;

  Future<void> _pick() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (result != null && result.files.isNotEmpty) setState(() => _file = result.files.first);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payroll Generator')),
      body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
        MuallimCard(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Container(width: 72, height: 72, decoration: BoxDecoration(color: AppColors.primaryGold.withValues(alpha: 0.12), shape: BoxShape.circle), child: const Icon(Icons.cloud_upload_outlined, color: AppColors.primaryGold, size: 34)),
            const SizedBox(height: 16),
            const Text('Upload Payroll PDF', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Upload a payroll document for AI extraction, validation, and payroll preparation.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.mutedText)),
            const SizedBox(height: 20),
            OutlinedButton.icon(onPressed: _pick, icon: const Icon(Icons.attach_file), label: const Text('Browse Files')),
            if (_file != null) ...[
              const SizedBox(height: 16),
              MuallimCard(backgroundColor: AppColors.elevatedCard, padding: const EdgeInsets.all(12), child: Row(children: [const Icon(Icons.picture_as_pdf, color: AppColors.error), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_file!.name, style: const TextStyle(fontWeight: FontWeight.w600)), Text('${((_file!.size) / 1024).toStringAsFixed(1)} KB', style: const TextStyle(color: AppColors.mutedText, fontSize: 12))])), const Icon(Icons.check_circle, color: AppColors.success)])),
            ],
          ]),
        ),
        const SizedBox(height: 20),
        MuallimGoldButton(label: 'Start Extraction', onPressed: _file == null ? null : () => context.push('${AppRoutes.system}/payroll/processing?file=${Uri.encodeComponent(_file!.name)}')),
        const SizedBox(height: 24),
        const MuallimSectionHeader(title: 'Recent Payroll Documents'),
        const SizedBox(height: 12),
        ...['October Payroll.pdf', 'September Payroll.pdf', 'August Payroll.pdf'].map((name) => Padding(padding: const EdgeInsets.only(bottom: 10), child: MuallimCard(padding: const EdgeInsets.all(14), child: Row(children: [const Icon(Icons.description_outlined, color: AppColors.primaryGold), const SizedBox(width: 12), Expanded(child: Text(name)), const Text('Processed', style: TextStyle(color: AppColors.success, fontSize: 12))])))),
      ]),
    );
  }
}
