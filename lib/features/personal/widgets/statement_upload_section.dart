import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_shadows.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../data/services/document_service.dart';
import '../../../data/services/statement_scanner_service.dart';
import '../../../shared/widgets/muallim_card.dart';

/// Multi-file upload, table scanner, calculation checker, stored file vault,
/// and responsive transaction breakdown for the Personal Dashboard.
class StatementUploadSection extends ConsumerStatefulWidget {
  const StatementUploadSection({super.key});

  @override
  ConsumerState<StatementUploadSection> createState() =>
      _StatementUploadSectionState();
}

class _StatementUploadSectionState
    extends ConsumerState<StatementUploadSection> {
  bool _scanning = false;
  bool _autoImportToLedger = true;
  String? _selectedStatementId;

  Future<void> _pickAndScanFiles() async {
    setState(() => _scanning = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        withData: true,
        type: FileType.any,
      );
      if (result == null || result.files.isEmpty) return;

      final notifier = ref.read(appStateProvider.notifier);
      final baseCurrency = ref.read(appStateProvider).settings.baseCurrency;
      var processed = 0;
      var totalTables = 0;
      var totalItems = 0;
      PersonalStatementRecord? lastRecord;

      for (final picked in result.files) {
        final bytes = picked.bytes;
        if (bytes == null) continue;
        final bundle = StatementScannerService.scanFile(
          bytes: bytes,
          fileName: picked.name,
          defaultCurrency: baseCurrency,
          uploadedAt: DateTime.now(),
        );
        await notifier.addPersonalStatement(
          bundle.record,
          bundle.document,
          importToLedger: _autoImportToLedger,
        );
        processed++;
        totalTables += bundle.record.tables.length;
        totalItems += bundle.record.items.length;
        lastRecord = bundle.record;
      }

      if (lastRecord != null) {
        setState(() => _selectedStatementId = lastRecord!.id);
      }

      if (mounted && processed > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Stored $processed file(s) · Scanned $totalTables table(s) · $totalItems transaction(s) found.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File scan failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Personal Data'),
        content: const Text(
          'This will remove all Personal transactions, uploaded statement files, and scanned tables so you can start fresh. Company & Trading data will stay untouched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Clear Data',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(appStateProvider.notifier).clearPersonalData();
      if (mounted) {
        setState(() => _selectedStatementId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Personal Dashboard data cleared.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final statements = [...state.personalStatements]
      ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
    final selected = statements.isEmpty
        ? null
        : statements.where((s) => s.id == _selectedStatementId).firstOrNull ??
            statements.first;

    final hasPersonalData =
        statements.isNotEmpty || state.personalTransactions.isNotEmpty;
    final displayCurrency = statements.isNotEmpty
        ? statements.first.currency
        : state.settings.baseCurrency;

    final scannedIncome =
        statements.fold<double>(0, (s, r) => s + r.totalIncome);
    final scannedExpense =
        statements.fold<double>(0, (s, r) => s + r.totalExpense);
    final scannedTax = statements.fold<double>(0, (s, r) => s + r.totalTax);
    final tableCount =
        statements.fold<int>(0, (s, r) => s + r.tables.length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MuallimCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 680;
                  final info = Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.softGoldBackground,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.primaryGold.withValues(alpha: 0.28),
                          ),
                        ),
                        child: const Icon(
                          Icons.document_scanner_outlined,
                          color: AppColors.primaryGold,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Statement & Table Scanner',
                              style: TextStyle(
                                color: AppColors.primaryText,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Upload 1 or multiple files (PDF, Excel .xlsx/.xls, CSV, JSON, or any file). Every table, income, expense, tax, calculation check, and upload date/time is stored.',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12.5,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );

                  final actionRow = Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _UploadGoldButton(
                        busy: _scanning,
                        onTap: _scanning ? null : _pickAndScanFiles,
                      ),
                      if (hasPersonalData)
                        OutlinedButton.icon(
                          onPressed: _scanning ? null : _confirmClearAll,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            foregroundColor: AppColors.error,
                            side: BorderSide(
                              color: AppColors.error.withValues(alpha: 0.35),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.delete_sweep_outlined, size: 17),
                          label: const Text(
                            'Clear Data',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                    ],
                  );

                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        info,
                        const SizedBox(height: 16),
                        actionRow,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: info),
                      const SizedBox(width: 16),
                      actionRow,
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.elevatedCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderSoft),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.sync_rounded,
                      size: 17,
                      color: AppColors.primaryGold,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Automatically add scanned transactions to Personal Ledger',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    Switch(
                      value: _autoImportToLedger,
                      activeThumbColor: AppColors.primaryGold,
                      onChanged: (v) => setState(() => _autoImportToLedger = v),
                    ),
                  ],
                ),
              ),
              if (statements.isNotEmpty) ...[
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final chips = [
                      _ScanMetricChip(
                        label: 'Files Stored',
                        value: '${statements.length}',
                        color: AppColors.primaryGold,
                      ),
                      _ScanMetricChip(
                        label: 'Tables Scanned',
                        value: '$tableCount',
                        color: AppColors.info,
                      ),
                      _ScanMetricChip(
                        label: 'Scanned Income',
                        value: AppFormatters.currency(
                          scannedIncome,
                          currency: displayCurrency,
                        ),
                        color: AppColors.success,
                      ),
                      _ScanMetricChip(
                        label: 'Scanned Expense',
                        value: AppFormatters.currency(
                          scannedExpense,
                          currency: displayCurrency,
                        ),
                        color: AppColors.error,
                      ),
                      _ScanMetricChip(
                        label: 'Scanned Tax',
                        value: AppFormatters.currency(
                          scannedTax,
                          currency: displayCurrency,
                        ),
                        color: AppColors.warning,
                      ),
                    ];
                    if (constraints.maxWidth < 600) {
                      const gap = 8.0;
                      final cols = constraints.maxWidth < 340 ? 1 : 2;
                      final w = (constraints.maxWidth - gap * (cols - 1)) / cols;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final c in chips) SizedBox(width: w, child: c),
                        ],
                      );
                    }
                    return Wrap(spacing: 10, runSpacing: 10, children: chips);
                  },
                ),
              ],
            ],
          ),
        ),
        if (statements.isNotEmpty) ...[
          const SizedBox(height: 16),
          for (final stmt in statements)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _StatementFileCard(
                statement: stmt,
                selected: selected?.id == stmt.id,
                onSelect: () => setState(() => _selectedStatementId = stmt.id),
                onInspect: () => _openInspector(context, stmt),
                onPreviewFile: () {
                  final doc = state.documents
                      .where((d) => d.id == stmt.documentId)
                      .firstOrNull;
                  if (doc != null) DocumentService.preview(context, doc);
                },
                onToggleType: stmt.items.isEmpty
                    ? null
                    : () => ref
                        .read(appStateProvider.notifier)
                        .toggleStatementDirection(stmt.id),
                onImport: stmt.importedToLedger || stmt.items.isEmpty
                    ? null
                    : () async {
                        final count = await ref
                            .read(appStateProvider.notifier)
                            .importStatementToLedger(stmt.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Imported $count transaction(s) from ${stmt.fileName}.',
                              ),
                            ),
                          );
                        }
                      },
                onDelete: () => _confirmDelete(context, stmt),
              ),
            ),
          if (selected != null) ...[
            const SizedBox(height: 8),
            _InlineStatementBreakdown(
              statement: selected,
              onOpenFull: () => _openInspector(context, selected),
            ),
          ],
        ],
      ],
    );
  }

  void _openInspector(BuildContext context, PersonalStatementRecord statement) {
    final doc = ref
        .read(appStateProvider)
        .documents
        .where((d) => d.id == statement.documentId)
        .firstOrNull;
    showDialog<void>(
      context: context,
      builder: (_) => _StatementInspectorDialog(
        statement: statement,
        document: doc,
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    PersonalStatementRecord statement,
  ) async {
    var removeTransactions = statement.importedToLedger;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Remove uploaded file'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Remove "${statement.fileName}" and its scanned tables from Personal Dashboard?',
              ),
              if (statement.importedToLedger) ...[
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: removeTransactions,
                  onChanged: (v) =>
                      setDialogState(() => removeTransactions = v ?? false),
                  title: const Text(
                    'Also remove transactions imported from this file',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Remove', style: TextStyle(color: AppColors.error)),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await ref.read(appStateProvider.notifier).deletePersonalStatement(
            statement.id,
            removeImportedTransactions: removeTransactions,
          );
    }
  }
}

class _UploadGoldButton extends StatelessWidget {
  const _UploadGoldButton({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: AppColors.goldGradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppShadows.goldGlow(alpha: 0.22),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF171104),
                  ),
                )
              else
                const Icon(
                  Icons.upload_file_rounded,
                  size: 18,
                  color: Color(0xFF171104),
                ),
              const SizedBox(width: 8),
              Text(
                busy ? 'Scanning files...' : 'Upload & Scan Files',
                style: const TextStyle(
                  color: Color(0xFF171104),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanMetricChip extends StatelessWidget {
  const _ScanMetricChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.mutedText,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatementFileCard extends StatelessWidget {
  const _StatementFileCard({
    required this.statement,
    required this.selected,
    required this.onSelect,
    required this.onInspect,
    required this.onPreviewFile,
    required this.onToggleType,
    required this.onImport,
    required this.onDelete,
  });

  final PersonalStatementRecord statement;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onInspect;
  final VoidCallback onPreviewFile;
  final VoidCallback? onToggleType;
  final VoidCallback? onImport;
  final VoidCallback onDelete;

  IconData get _icon {
    final ext = statement.extension.toLowerCase();
    if (ext == 'pdf') return Icons.picture_as_pdf_rounded;
    if (ext == 'xlsx' || ext == 'xls' || ext == 'csv' || ext == 'tsv') {
      return Icons.table_chart_rounded;
    }
    if (const ['png', 'jpg', 'jpeg', 'webp'].contains(ext)) {
      return Icons.image_outlined;
    }
    return Icons.insert_drive_file_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final uploadedStamp =
        '${AppFormatters.date(statement.uploadedAt)} · ${AppFormatters.time(statement.uploadedAt)}';
    final treatedAsIncome = statement.totalIncome >= statement.totalExpense;

    return MuallimCard(
      onTap: onSelect,
      borderColor: selected ? AppColors.primaryGold.withValues(alpha: 0.55) : null,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.softGoldBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primaryGold.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(_icon, color: AppColors.primaryGold, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          statement.fileName,
                          style: const TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.elevatedCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.borderSoft),
                          ),
                          child: Text(
                            '${statement.typeLabel} · ${statement.sizeLabel} · ${statement.currency}',
                            style: const TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Uploaded $uploadedStamp  ·  ${statement.tables.length} table(s)  ·  ${statement.items.length} entry(s)',
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 11.5,
                      ),
                    ),
                    if (statement.statusNote.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        statement.statusNote,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MiniAmountTag(
                label: 'Income',
                amount: AppFormatters.currency(
                  statement.totalIncome,
                  currency: statement.currency,
                ),
                color: AppColors.success,
              ),
              _MiniAmountTag(
                label: 'Expense',
                amount: AppFormatters.currency(
                  statement.totalExpense,
                  currency: statement.currency,
                ),
                color: AppColors.error,
              ),
              _MiniAmountTag(
                label: 'Tax',
                amount: AppFormatters.currency(
                  statement.totalTax,
                  currency: statement.currency,
                ),
                color: AppColors.warning,
              ),
              if (statement.subtotalAmount > 0)
                _MiniAmountTag(
                  label: 'Subtotal',
                  amount: AppFormatters.currency(
                    statement.subtotalAmount,
                    currency: statement.currency,
                  ),
                  color: AppColors.info,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: onInspect,
                icon: const Icon(Icons.table_view_rounded, size: 16),
                label: const Text('Tables & Details'),
              ),
              TextButton.icon(
                onPressed: onPreviewFile,
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text('Open File'),
              ),
              if (onToggleType != null)
                TextButton.icon(
                  onPressed: onToggleType,
                  icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                  label: Text(
                    treatedAsIncome ? 'Switch to Expense' : 'Switch to Income',
                  ),
                ),
              if (onImport != null)
                TextButton.icon(
                  onPressed: onImport,
                  icon: const Icon(Icons.playlist_add_check_rounded, size: 16),
                  label: const Text('Import Ledger'),
                ),
              IconButton(
                tooltip: 'Remove file',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniAmountTag extends StatelessWidget {
  const _MiniAmountTag({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        '$label: $amount',
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CalculationChecksCard extends StatelessWidget {
  const _CalculationChecksCard({required this.checks});

  final List<String> checks;

  @override
  Widget build(BuildContext context) {
    if (checks.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softGoldBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.calculate_outlined, size: 17, color: AppColors.primaryGold),
              SizedBox(width: 8),
              Text(
                'Calculation & Tax Verification',
                style: TextStyle(
                  color: AppColors.primaryGold,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final line in checks)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    line.contains('Mismatch')
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 14,
                    color: line.contains('Mismatch')
                        ? AppColors.warning
                        : AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      line,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 12,
                        height: 1.4,
                      ),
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

class _InlineStatementBreakdown extends StatefulWidget {
  const _InlineStatementBreakdown({
    required this.statement,
    required this.onOpenFull,
  });

  final PersonalStatementRecord statement;
  final VoidCallback onOpenFull;

  @override
  State<_InlineStatementBreakdown> createState() =>
      _InlineStatementBreakdownState();
}

class _InlineStatementBreakdownState extends State<_InlineStatementBreakdown> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final s = widget.statement;
    final filtered = s.items.where((item) {
      return switch (_filter) {
        'expense' => item.type == TransactionType.expense,
        'income' => item.type == TransactionType.income,
        'tax' => item.isTax || item.taxAmount > 0,
        _ => true,
      };
    }).toList();

    return MuallimCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 520;
              final heading = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Scanned Details · ${s.fileName}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Uploaded ${AppFormatters.date(s.uploadedAt)} at ${AppFormatters.time(s.uploadedAt)} · ${s.tables.length} table(s)',
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 12,
                    ),
                  ),
                ],
              );
              final btn = TextButton.icon(
                onPressed: widget.onOpenFull,
                icon: const Icon(Icons.open_in_full_rounded, size: 16),
                label: const Text('Full Table View'),
              );
              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [heading, const SizedBox(height: 6), btn],
                );
              }
              return Row(
                children: [
                  Expanded(child: heading),
                  btn,
                ],
              );
            },
          ),
          if (s.calculationChecks.isNotEmpty) ...[
            const SizedBox(height: 14),
            _CalculationChecksCard(checks: s.calculationChecks),
          ],
          const SizedBox(height: 16),
          if (s.tables.isNotEmpty) ...[
            for (final table in s.tables) ...[
              _ScannedTablePreview(table: table, maxRows: 8),
              const SizedBox(height: 16),
            ],
          ],
          if (s.items.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChipBtn(
                  label: 'All (${s.items.length})',
                  selected: _filter == 'all',
                  onTap: () => setState(() => _filter = 'all'),
                ),
                _FilterChipBtn(
                  label: 'Each Expense (${s.expenseItems.length})',
                  selected: _filter == 'expense',
                  onTap: () => setState(() => _filter = 'expense'),
                ),
                _FilterChipBtn(
                  label: 'Income (${s.incomeItems.length})',
                  selected: _filter == 'income',
                  onTap: () => setState(() => _filter = 'income'),
                ),
                _FilterChipBtn(
                  label: 'Tax (${s.taxItems.length})',
                  selected: _filter == 'tax',
                  onTap: () => setState(() => _filter = 'tax'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final item in filtered.take(10))
              _ScannedItemTile(item: item),
            if (filtered.length > 10)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: widget.onOpenFull,
                  child: Text('View all ${filtered.length} transactions'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ScannedTablePreview extends StatefulWidget {
  const _ScannedTablePreview({
    required this.table,
    this.maxRows,
  });

  final ScannedTable table;
  final int? maxRows;

  @override
  State<_ScannedTablePreview> createState() => _ScannedTablePreviewState();
}

class _ScannedTablePreviewState extends State<_ScannedTablePreview> {
  bool? _cardModeOverride;

  @override
  Widget build(BuildContext context) {
    final rows = widget.maxRows != null && widget.table.rows.length > widget.maxRows!
        ? widget.table.rows.take(widget.maxRows!).toList()
        : widget.table.rows;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 540;
        final useCards = _cardModeOverride ?? isNarrow;

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.elevatedCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderSoft),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.table_rows_rounded,
                      size: 16,
                      color: AppColors.primaryGold,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.table.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${widget.table.rows.length} row(s)',
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: useCards ? 'Switch to Grid Table' : 'Switch to Card View',
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          setState(() => _cardModeOverride = !useCards),
                      icon: Icon(
                        useCards
                            ? Icons.grid_on_rounded
                            : Icons.view_agenda_outlined,
                        size: 16,
                        color: AppColors.primaryGold,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.borderSoft),
              if (useCards)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      for (var rIdx = 0; rIdx < rows.length; rIdx++) ...[
                        if (rIdx > 0) const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.cardBackground,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.borderSoft),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var cIdx = 0;
                                  cIdx < widget.table.headers.length;
                                  cIdx++)
                                if (cIdx < rows[rIdx].length &&
                                    rows[rIdx][cIdx].trim().isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 5),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          width: 110,
                                          child: Text(
                                            widget.table.headers[cIdx],
                                            style: const TextStyle(
                                              color: AppColors.primaryGold,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            rows[rIdx][cIdx],
                                            style: const TextStyle(
                                              color: AppColors.primaryText,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: DataTable(
                      headingRowHeight: 40,
                      dataRowMinHeight: 36,
                      dataRowMaxHeight: 48,
                      columnSpacing: 20,
                      headingTextStyle: const TextStyle(
                        color: AppColors.primaryGold,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                      dataTextStyle: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 12,
                      ),
                      columns: [
                        for (final h in widget.table.headers) DataColumn(label: Text(h)),
                      ],
                      rows: [
                        for (final r in rows)
                          DataRow(
                            cells: [
                              for (var i = 0; i < widget.table.headers.length; i++)
                                DataCell(
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 240),
                                    child: Text(
                                      i < r.length ? r[i] : '',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ScannedItemTile extends StatelessWidget {
  const _ScannedItemTile({required this.item});

  final ScannedTransactionItem item;

  @override
  Widget build(BuildContext context) {
    final isIncome = item.type == TransactionType.income;
    final color = isIncome ? AppColors.success : AppColors.error;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.elevatedCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
              size: 16,
              color: color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.category} · ${AppFormatters.date(item.date)} · ${item.tableName} (row ${item.rowNumber})'
                  '${item.taxAmount > 0 ? ' · Tax: ${AppFormatters.currency(item.taxAmount, currency: item.currency)}' : ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 11,
                  ),
                ),
                if (item.notes.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.notes,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${isIncome ? '+' : '−'}${AppFormatters.currency(item.amount, currency: item.currency)}',
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipBtn extends StatelessWidget {
  const _FilterChipBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.softGoldBackground,
      labelStyle: TextStyle(
        color: selected ? AppColors.primaryGold : AppColors.secondaryText,
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}

class _StatementInspectorDialog extends StatefulWidget {
  const _StatementInspectorDialog({
    required this.statement,
    this.document,
  });

  final PersonalStatementRecord statement;
  final AppDocument? document;

  @override
  State<_StatementInspectorDialog> createState() =>
      _StatementInspectorDialogState();
}

class _StatementInspectorDialogState extends State<_StatementInspectorDialog> {
  String _txFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final s = widget.statement;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth < 640;

    final items = s.items.where((item) {
      return switch (_txFilter) {
        'expense' => item.type == TransactionType.expense,
        'income' => item.type == TransactionType.income,
        'tax' => item.isTax || item.taxAmount > 0,
        _ => true,
      };
    }).toList();

    return Dialog(
      insetPadding: EdgeInsets.all(compact ? 10 : 20),
      backgroundColor: AppColors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.borderSoft),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080, maxHeight: 840),
        child: DefaultTabController(
          length: 2,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(compact ? 14 : 22, 16, 8, 10),
                child: Row(
                  children: [
                    const Icon(Icons.description_outlined, color: AppColors.primaryGold),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${s.typeLabel} · ${s.sizeLabel} · Uploaded ${AppFormatters.date(s.uploadedAt)} at ${AppFormatters.time(s.uploadedAt)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.document != null) ...[
                      IconButton(
                        tooltip: 'Open original file',
                        onPressed: () =>
                            DocumentService.preview(context, widget.document!),
                        icon: const Icon(Icons.visibility_outlined),
                      ),
                      IconButton(
                        tooltip: 'Save file copy',
                        onPressed: () =>
                            DocumentService.save(widget.document!, context: context),
                        icon: const Icon(Icons.download_rounded),
                      ),
                    ],
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _ScanMetricChip(
                          label: 'Total Income',
                          value: AppFormatters.currency(s.totalIncome, currency: s.currency),
                          color: AppColors.success,
                        ),
                        _ScanMetricChip(
                          label: 'Total Expense',
                          value: AppFormatters.currency(s.totalExpense, currency: s.currency),
                          color: AppColors.error,
                        ),
                        _ScanMetricChip(
                          label: 'Total Tax',
                          value: AppFormatters.currency(s.totalTax, currency: s.currency),
                          color: AppColors.warning,
                        ),
                        _ScanMetricChip(
                          label: 'Net Balance',
                          value: AppFormatters.currency(s.netAmount, currency: s.currency),
                          color: AppColors.primaryGold,
                        ),
                      ],
                    ),
                    if (s.calculationChecks.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _CalculationChecksCard(checks: s.calculationChecks),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const TabBar(
                indicatorColor: AppColors.primaryGold,
                labelColor: AppColors.primaryGold,
                unselectedLabelColor: AppColors.secondaryText,
                tabs: [
                  Tab(text: 'All Scanned Tables'),
                  Tab(text: 'Transactions & Expenses'),
                ],
              ),
              const Divider(height: 1, color: AppColors.borderSoft),
              Expanded(
                child: TabBarView(
                  children: [
                    s.tables.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                s.statusNote.isEmpty
                                    ? 'No structured tables found in this file.'
                                    : s.statusNote,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppColors.secondaryText),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.all(compact ? 12 : 20),
                            itemCount: s.tables.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 16),
                            itemBuilder: (_, i) => _ScannedTablePreview(table: s.tables[i]),
                          ),
                    Padding(
                      padding: EdgeInsets.all(compact ? 12 : 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _FilterChipBtn(
                                label: 'All (${s.items.length})',
                                selected: _txFilter == 'all',
                                onTap: () => setState(() => _txFilter = 'all'),
                              ),
                              _FilterChipBtn(
                                label: 'Each Expense (${s.expenseItems.length})',
                                selected: _txFilter == 'expense',
                                onTap: () => setState(() => _txFilter = 'expense'),
                              ),
                              _FilterChipBtn(
                                label: 'Income (${s.incomeItems.length})',
                                selected: _txFilter == 'income',
                                onTap: () => setState(() => _txFilter = 'income'),
                              ),
                              _FilterChipBtn(
                                label: 'Tax (${s.taxItems.length})',
                                selected: _txFilter == 'tax',
                                onTap: () => setState(() => _txFilter = 'tax'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: items.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No matching transactions in this file.',
                                      style: TextStyle(color: AppColors.secondaryText),
                                    ),
                                  )
                                : ListView.builder(
                                    itemCount: items.length,
                                    itemBuilder: (_, i) => _ScannedItemTile(item: items[i]),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
