import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../data/services/document_service.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';
import '../../../../shared/widgets/muallim_section_header.dart';
import '../../payroll/payroll_providers.dart';

class PayrollGeneratorScreen extends ConsumerStatefulWidget {
  const PayrollGeneratorScreen({super.key});

  @override
  ConsumerState<PayrollGeneratorScreen> createState() => _PayrollGeneratorScreenState();
}

class _PayrollGeneratorScreenState extends ConsumerState<PayrollGeneratorScreen> {
  PlatformFile? _file;
  String? _error;
  bool _starting = false;

  Future<void> _pick() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.bytes == null) {
      setState(() => _error = 'The selected PDF could not be read.');
      return;
    }
    if (file.bytes!.length > 20 * 1024 * 1024) {
      setState(() => _error = 'Payroll PDFs must be 20 MB or smaller.');
      return;
    }
    setState(() {
      _file = file;
      _error = null;
    });
  }

  Future<void> _start() async {
    final file = _file;
    if (file == null || file.bytes == null) return;
    final state = ref.read(appStateProvider);
    if (state.employees.isEmpty) {
      setState(() => _error = 'Add at least one employee before extracting payroll.');
      return;
    }
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final bytes = file.bytes!;
      final document = AppDocument(
        id: const Uuid().v4(),
        name: file.name,
        extension: 'pdf',
        mimeType: 'application/pdf',
        sizeBytes: bytes.length,
        category: 'Payroll Documents',
        date: DateTime.now(),
        bytesBase64: base64Encode(bytes),
      );
      await ref.read(appStateProvider.notifier).addDocument(document);
      ref.read(pendingPayrollFileProvider.notifier).state = PendingPayrollFile(
        name: file.name,
        bytes: bytes,
        documentId: document.id,
      );
      ref.read(extractedPayrollProvider.notifier).state = null;
      if (mounted) context.push('${AppRoutes.system}/payroll/processing');
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final recent = state.documents
        .where((d) => d.category == 'Payroll Documents')
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return Scaffold(
      appBar: AppBar(title: const Text('Payroll Generator')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.upload_file_outlined,
                    color: AppColors.primaryGold,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Upload Payroll PDF',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Select a text-based PDF. Employee names or IDs are matched '
                  'against your employee records, then every amount is reviewed '
                  'before anything is approved.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.mutedText, height: 1.5),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: _starting ? null : _pick,
                  icon: const Icon(Icons.attach_file),
                  label: const Text('Browse Files'),
                ),
                if (_file != null) ...[
                  const SizedBox(height: 16),
                  MuallimCard(
                    backgroundColor: AppColors.elevatedCard,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(Icons.picture_as_pdf, color: AppColors.error),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _file!.name,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                '${(_file!.size / 1024).toStringAsFixed(1)} KB',
                                style: const TextStyle(
                                  color: AppColors.mutedText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove',
                          onPressed: () => setState(() => _file = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.error, fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          MuallimGoldButton(
            label: 'Start Extraction',
            onPressed: (_file == null || _starting) ? null : _start,
            isLoading: _starting,
          ),
          if (state.employees.isEmpty) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () => context.push('${AppRoutes.system}/employees/add'),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
              label: const Text('Add your first employee'),
            ),
          ],
          const SizedBox(height: 28),
          MuallimSectionHeader(
            title: 'Recent Payroll Documents',
            subtitle: '${recent.length} uploaded',
          ),
          const SizedBox(height: 12),
          if (recent.isEmpty)
            const MuallimCard(
              padding: EdgeInsets.all(20),
              child: Text(
                'No payroll PDFs uploaded yet.',
                style: TextStyle(color: AppColors.mutedText),
              ),
            )
          else
            ...recent.take(6).map(
                  (doc) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MuallimCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => DocumentService.preview(context, doc),
                      child: Row(
                        children: [
                          const Icon(Icons.description_outlined,
                              color: AppColors.primaryGold),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doc.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${AppFormatters.date(doc.date)} • ${doc.size}',
                                  style: const TextStyle(
                                    color: AppColors.mutedText,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.visibility_outlined, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
