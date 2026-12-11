import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../data/services/document_service.dart';
import '../../../../data/services/financial_calculator.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_states.dart';

/// Company income and expense ledger. The route stays `/system/expenses` so
/// existing navigation keeps working while the screen now covers both sides of
/// the company ledger.
class CompanyExpensesScreen extends ConsumerStatefulWidget {
  const CompanyExpensesScreen({super.key});

  @override
  ConsumerState<CompanyExpensesScreen> createState() => _CompanyExpensesScreenState();
}

class _CompanyExpensesScreenState extends ConsumerState<CompanyExpensesScreen> {
  String _query = '';
  TransactionType? _type;
  DateTime? _from;
  DateTime? _to;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final base = state.settings.baseCurrency;
    final txs = state.companyTransactions.where((tx) {
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          tx.title.toLowerCase().contains(q) ||
          tx.category.toLowerCase().contains(q) ||
          tx.description.toLowerCase().contains(q);
      final matchesType = _type == null || tx.type == _type;
      return matchesQuery && matchesType && _withinRange(tx.date);
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Company Income & Expenses'),
        actions: [
          IconButton(
            tooltip: 'Add company transaction',
            onPressed: () => _openEditor(initialType: _type ?? TransactionType.expense),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              0,
            ),
            child: _summaryCard(state, txs),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.md,
              AppSpacing.screenPadding,
              0,
            ),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search company transactions',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _typeChip('All', null),
                          _typeChip('Income', TransactionType.income),
                          _typeChip('Expenses', TransactionType.expense),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isFrom: true),
                        icon: const Icon(Icons.event_outlined, size: 16),
                        label: Text(
                          _from == null ? 'From date' : AppFormatters.date(_from!),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isFrom: false),
                        icon: const Icon(Icons.event_available_outlined, size: 16),
                        label: Text(
                          _to == null ? 'To date' : AppFormatters.date(_to!),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (_from != null || _to != null)
                      IconButton(
                        tooltip: 'Clear date range',
                        onPressed: () => setState(() {
                          _from = null;
                          _to = null;
                        }),
                        icon: const Icon(Icons.close_rounded),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: txs.isEmpty
                ? MuallimEmptyState(
                    icon: Icons.request_quote_outlined,
                    title: state.companyTransactions.isEmpty
                        ? 'No company transactions yet'
                        : 'No matching transactions',
                    message: state.companyTransactions.isEmpty
                        ? 'Record company income and expenses to see the live ledger here.'
                        : 'Try another search, type or date range.',
                    actionLabel: state.companyTransactions.isEmpty
                        ? 'Add transaction'
                        : null,
                    onAction: state.companyTransactions.isEmpty
                        ? () => _openEditor(
                              initialType: _type ?? TransactionType.expense,
                            )
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      AppSpacing.sm,
                      AppSpacing.screenPadding,
                      24,
                    ),
                    itemCount: txs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final tx = txs[index];
                      return _transactionTile(state, tx, base);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _typeChip(String label, TransactionType? value) {
    return ChoiceChip(
      label: Text(label),
      selected: _type == value,
      onSelected: (_) => setState(() => _type = value),
    );
  }

  Widget _summaryCard(AppState state, List<MoneyTransaction> txs) {
    var income = 0.0;
    var expense = 0.0;
    for (final tx in txs) {
      final value = FinancialCalculator.transaction(state, tx);
      if (tx.type == TransactionType.income) {
        income += value;
      } else {
        expense += value;
      }
    }
    final net = income - expense;
    final base = state.settings.baseCurrency;

    return MuallimCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _metric(
                  'Income',
                  AppFormatters.currency(income, currency: base),
                  AppColors.success,
                ),
              ),
              Expanded(
                child: _metric(
                  'Expenses',
                  AppFormatters.currency(expense, currency: base),
                  AppColors.error,
                ),
              ),
              Expanded(
                child: _metric(
                  'Net',
                  AppFormatters.currency(net, currency: base),
                  net < 0 ? AppColors.error : AppColors.primaryGold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Totals normalized to $base using the saved exchange rates',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 16),
          ),
        ),
      ],
    );
  }

  Widget _transactionTile(AppState state, MoneyTransaction tx, String base) {
    final isIncome = tx.type == TransactionType.income;
    final converted = FinancialCalculator.transaction(state, tx);
    final accent = isIncome ? AppColors.success : AppColors.error;

    return MuallimCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
              color: accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  '${tx.category} • ${AppFormatters.date(tx.date)} • ${tx.paymentMethod}',
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                ),
                if (tx.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    tx.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                ],
                if (tx.currency != base) ...[
                  const SizedBox(height: 2),
                  Text(
                    '≈ ${AppFormatters.currency(converted, currency: base)}',
                    style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${AppFormatters.currency(tx.amount, currency: tx.currency)}',
                style: TextStyle(color: accent, fontWeight: FontWeight.w700),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (tx.attachmentDocumentId != null)
                    IconButton(
                      tooltip: 'View receipt',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _previewReceipt(tx),
                      icon: const Icon(Icons.attach_file_rounded, size: 18),
                    ),
                  IconButton(
                    tooltip: 'Edit',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openEditor(existing: tx),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _delete(tx),
                    icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _withinRange(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    if (_from != null) {
      final from = DateTime(_from!.year, _from!.month, _from!.day);
      if (day.isBefore(from)) return false;
    }
    if (_to != null) {
      final to = DateTime(_to!.year, _to!.month, _to!.day);
      if (day.isAfter(to)) return false;
    }
    return true;
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final current = isFrom ? _from : _to;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _from = picked;
        if (_to != null && _to!.isBefore(picked)) _to = picked;
      } else {
        _to = picked;
        if (_from != null && _from!.isAfter(picked)) _from = picked;
      }
    });
  }

  Future<void> _openEditor({
    MoneyTransaction? existing,
    TransactionType initialType = TransactionType.expense,
  }) async {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TransactionEditorDialog(
        existing: existing,
        initialType: initialType,
      ),
    );
  }

  Future<void> _previewReceipt(MoneyTransaction tx) async {
    final document = ref
        .read(appStateProvider)
        .documents
        .where((d) => d.id == tx.attachmentDocumentId)
        .firstOrNull;
    if (document == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The receipt file is no longer available.')),
      );
      return;
    }
    await DocumentService.preview(context, document);
  }

  Future<void> _delete(MoneyTransaction tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: Text('"${tx.title}" will be archived and removed from the ledger.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(appStateProvider.notifier).deleteCompanyTransaction(tx.id);
    } on AppDataException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete the transaction: $error')),
      );
    }
  }
}

class _TransactionEditorDialog extends ConsumerStatefulWidget {
  const _TransactionEditorDialog({
    this.existing,
    required this.initialType,
  });

  final MoneyTransaction? existing;
  final TransactionType initialType;

  @override
  ConsumerState<_TransactionEditorDialog> createState() =>
      _TransactionEditorDialogState();
}

class _TransactionEditorDialogState
    extends ConsumerState<_TransactionEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _description;
  late final String _transactionId;
  late TransactionType _type;
  late String _currency;
  late DateTime _date;
  late String _paymentMethod;
  String? _categoryId;
  String? _attachmentDocumentId;
  bool _saving = false;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final state = ref.read(appStateProvider);
    _transactionId = existing?.id ?? const Uuid().v4();
    _type = existing?.type ?? widget.initialType;
    _currency = existing?.currency ?? state.settings.baseCurrency;
    _date = existing?.date ?? DateTime.now();
    _paymentMethod = existing?.paymentMethod ?? 'Bank Transfer';
    _attachmentDocumentId = existing?.attachmentDocumentId;
    _title = TextEditingController(text: existing?.title ?? '');
    _amount = TextEditingController(
      text: existing == null ? '' : _editableAmount(existing.amount),
    );
    _description = TextEditingController(text: existing?.description ?? '');

    final categories = _categoriesFor(_type);
    if (categories.isEmpty) {
      _categoryId = null;
    } else if (existing?.categoryId != null &&
        categories.any((c) => c.id == existing!.categoryId)) {
      _categoryId = existing!.categoryId;
    } else {
      _categoryId = categories
              .where((c) => c.name == existing?.category)
              .firstOrNull
              ?.id ??
          categories.first.id;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  List<Category> _categoriesFor(TransactionType type) {
    return ref
        .read(appStateProvider)
        .categories
        .where((category) => category.type == type && !category.isArchived)
        .toList();
  }

  static String _editableAmount(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();

  @override
  Widget build(BuildContext context) {
    final categories = _categoriesFor(_type);
    final selectedCategory = categories
            .where((category) => category.id == _categoryId)
            .firstOrNull ??
        categories.firstOrNull;
    final attachment = ref
        .watch(appStateProvider)
        .documents
        .where((document) => document.id == _attachmentDocumentId)
        .firstOrNull;

    return AlertDialog(
      insetPadding: const EdgeInsets.all(20),
      title: Text(widget.existing == null ? 'Add transaction' : 'Edit transaction'),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.errorSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Expense'),
                      selected: _type == TransactionType.expense,
                      onSelected: (_) => _setType(TransactionType.expense),
                    ),
                    ChoiceChip(
                      label: const Text('Income'),
                      selected: _type == TransactionType.income,
                      onSelected: (_) => _setType(TransactionType.income),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (value) => AppValidators.required(value, 'Title'),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _amount,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Amount'),
                        validator: AppValidators.amount,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 130,
                      child: DropdownButtonFormField<String>(
                        initialValue: _currency,
                        decoration: const InputDecoration(labelText: 'Currency'),
                        items: ref
                            .watch(appStateProvider)
                            .currencies
                            .map((currency) =>
                                DropdownMenuItem(value: currency, child: Text(currency)))
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _currency = value ?? _currency),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey('category-${_type.name}'),
                  initialValue: selectedCategory?.id,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: categories
                      .map((category) => DropdownMenuItem(
                            value: category.id,
                            child: Text(category.name),
                          ))
                      .toList(),
                  onChanged: categories.isEmpty
                      ? null
                      : (value) => setState(() => _categoryId = value),
                  validator: (_) =>
                      categories.isEmpty ? 'No categories are available for this type.' : null,
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Date'),
                  subtitle: Text(AppFormatters.date(_date)),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: _pickDate,
                ),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: _paymentMethod,
                  decoration: const InputDecoration(labelText: 'Payment Method'),
                  items: const [
                    'Cash',
                    'Bank Transfer',
                    'Credit/Debit Card',
                    'Cheque',
                    'Other',
                  ]
                      .map((method) =>
                          DropdownMenuItem(value: method, child: Text(method)))
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _paymentMethod = value ?? _paymentMethod),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderSoft),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.receipt_long_outlined,
                          color: AppColors.primaryGold, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          attachment?.name ?? 'No receipt attached',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      if (attachment != null)
                        IconButton(
                          tooltip: 'Preview receipt',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => DocumentService.preview(context, attachment),
                          icon: const Icon(Icons.visibility_outlined, size: 19),
                        ),
                      if (attachment != null)
                        IconButton(
                          tooltip: 'Remove receipt',
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              setState(() => _attachmentDocumentId = null),
                          icon: const Icon(Icons.close_rounded, size: 19),
                        ),
                      const SizedBox(width: 4),
                      TextButton.icon(
                        onPressed: _uploading || _saving ? null : _pickReceipt,
                        icon: _uploading
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.upload_file_outlined, size: 18),
                        label: Text(attachment == null ? 'Attach' : 'Replace'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.existing == null ? 'Add' : 'Save changes'),
        ),
      ],
    );
  }

  void _setType(TransactionType type) {
    if (_type == type) return;
    final categories = _categoriesFor(type);
    setState(() {
      _type = type;
      _categoryId = categories.isEmpty ? null : categories.first.id;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickReceipt() async {
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(withData: true);
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        throw const AppDataException('The selected file could not be read.');
      }
      if (bytes.length > 20 * 1024 * 1024) {
        throw const AppDataException('Files must be 20 MB or smaller.');
      }
      final extension = (file.extension ?? 'file').toLowerCase();
      final document = AppDocument(
        id: const Uuid().v4(),
        name: file.name,
        extension: extension,
        mimeType: _mimeType(extension),
        sizeBytes: bytes.length,
        category: 'Company Documents',
        date: DateTime.now(),
        linkedEntityType: 'companyTransaction',
        linkedEntityId: _transactionId,
        bytesBase64: base64Encode(bytes),
      );
      await ref.read(appStateProvider.notifier).addDocument(document);
      if (!mounted) return;
      setState(() => _attachmentDocumentId = document.id);
    } on AppDataException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not attach the receipt: $error');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final categories = _categoriesFor(_type);
      final category = categories
              .where((item) => item.id == _categoryId)
              .firstOrNull ??
          categories.firstOrNull;
      final amount = double.tryParse(_amount.text.replaceAll(',', ''));
      if (amount == null || amount <= 0) {
        throw const AppDataException('Enter a valid amount greater than zero.');
      }
      final existing = widget.existing;
      final transaction = MoneyTransaction(
        id: _transactionId,
        title: _title.text.trim(),
        category: category?.name ?? existing?.category ?? 'Other',
        categoryId: category?.id,
        amount: amount,
        currency: _currency,
        date: _date,
        paymentMethod: _paymentMethod,
        type: _type,
        description: _description.text.trim(),
        attachmentDocumentId: _attachmentDocumentId,
        createdAt: existing?.createdAt,
        updatedAt: DateTime.now(),
      );
      final notifier = ref.read(appStateProvider.notifier);
      if (existing != null) {
        await notifier.updateCompanyTransaction(transaction);
      } else {
        await notifier.addCompanyTransaction(transaction);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AppDataException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.message;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save the transaction: $error';
        });
      }
    }
  }

  static String _mimeType(String extension) {
    return switch (extension) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'txt' => 'text/plain',
      'csv' => 'text/csv',
      'xls' => 'application/vnd.ms-excel',
      'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'doc' => 'application/msword',
      'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      _ => 'application/octet-stream',
    };
  }
}
