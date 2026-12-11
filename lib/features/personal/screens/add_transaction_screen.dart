import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/validators.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../data/services/document_service.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_gold_button.dart';
import '../../../shared/widgets/muallim_states.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key, this.initialType, this.transactionId});

  final String? initialType;
  final String? transactionId;

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  static const List<String> _paymentMethods = [
    'Cash',
    'Bank Transfer',
    'Credit/Debit Card',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  late final String _transactionId;
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _description = TextEditingController();

  late TransactionType _type;
  String _currency = 'USD';
  String? _categoryId;
  String _payment = 'Cash';
  DateTime _date = DateTime.now();
  bool _loading = false;
  String? _error;

  MoneyTransaction? _existing;
  AppDocument? _pendingDocument;
  bool _removeAttachment = false;

  @override
  void initState() {
    super.initState();
    _transactionId = widget.transactionId ?? const Uuid().v4();
    _type = widget.initialType == 'income'
        ? TransactionType.income
        : TransactionType.expense;

    final state = ref.read(appStateProvider);
    _currency = state.settings.baseCurrency;

    final id = widget.transactionId;
    if (id != null) {
      final tx = state.personalTransactions.where((e) => e.id == id).firstOrNull;
      if (tx != null) {
        _existing = tx;
        _type = tx.type;
        _title.text = tx.title;
        _amount.text = tx.amount.toStringAsFixed(2);
        _currency = tx.currency;
        _payment = tx.paymentMethod;
        _date = tx.date;
        _description.text = tx.description;
        _categoryId = tx.categoryId ??
            _categoryIdForName(state.categories, tx.type, tx.category);
      }
    }
    _categoryId ??= _firstCategoryId(state, _type);
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  static String? _categoryIdForName(
    List<Category> categories,
    TransactionType type,
    String name,
  ) {
    for (final category in categories) {
      if (category.type == type && category.name.toLowerCase() == name.toLowerCase()) {
        return category.id;
      }
    }
    return null;
  }

  static String? _firstCategoryId(AppState state, TransactionType type) {
    for (final category in state.categories) {
      if (category.type == type && !category.isArchived) return category.id;
    }
    return null;
  }

  List<Category> _categoriesFor(AppState state) {
    final categories = state.categories
        .where((c) => c.type == _type && !c.isArchived)
        .toList();
    final selected = _categoryId;
    if (selected != null && categories.every((c) => c.id != selected)) {
      final archived = state.categories.where((c) => c.id == selected).firstOrNull;
      if (archived != null) {
        categories.add(archived);
      } else if (_existing?.categoryId == selected) {
        categories.add(
          Category(
            id: selected,
            name: _existing!.category,
            type: _type,
          ),
        );
      }
    }
    return categories;
  }

  String? _effectiveCategoryId(List<Category> categories) {
    if (_categoryId != null && categories.any((c) => c.id == _categoryId)) {
      return _categoryId;
    }
    return categories.isEmpty ? null : categories.first.id;
  }

  void _onTypeChanged(TransactionType? type) {
    if (type == null || type == _type) return;
    setState(() {
      _type = type;
      _categoryId = _firstCategoryId(ref.read(appStateProvider), type);
      _error = null;
    });
  }

  Future<void> _pickAttachment() async {
    setState(() => _error = null);
    try {
      final result = await FilePicker.platform.pickFiles(withData: true);
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        setState(() => _error = 'The selected file could not be read.');
        return;
      }
      if (bytes.length > 20 * 1024 * 1024) {
        setState(() => _error = 'Attachments must be 20 MB or smaller.');
        return;
      }
      final extension = (file.extension ?? 'file').toLowerCase();
      setState(() {
        _pendingDocument = AppDocument(
          id: const Uuid().v4(),
          name: file.name,
          extension: extension,
          mimeType: _mimeType(extension),
          sizeBytes: bytes.length,
          category: 'Personal Receipts',
          date: DateTime.now(),
          linkedEntityType: 'personalTransaction',
          linkedEntityId: _transactionId,
          bytesBase64: base64Encode(bytes),
          notes: 'Receipt attached to a personal transaction.',
        );
        _removeAttachment = false;
        _error = null;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not read the selected file: $error');
      }
    }
  }

  void _removeCurrentAttachment() {
    setState(() {
      _pendingDocument = null;
      _removeAttachment = true;
    });
  }

  Future<void> _previewAttachment(AppState state) async {
    final pending = _pendingDocument;
    if (pending != null) {
      await DocumentService.preview(context, pending);
      return;
    }
    final documentId = _existing?.attachmentDocumentId;
    if (documentId == null) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('File not available'),
            content: const Text(
              'This transaction references an older attachment that has no stored file.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
      return;
    }
    final document =
        state.documents.where((d) => d.id == documentId).firstOrNull;
    if (document == null) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('File not available'),
            content: const Text(
              'The linked document could not be found in this workspace.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
      return;
    }
    await DocumentService.preview(context, document);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final state = ref.read(appStateProvider);
    final categories = _categoriesFor(state);
    final selectedId = _effectiveCategoryId(categories);
    final category = categories.where((c) => c.id == selectedId).firstOrNull;
    if (category == null) {
      setState(() => _error = 'No category is available for this transaction type.');
      return;
    }
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter an amount greater than zero.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    AppDocument? createdDocument;
    try {
      var attachment = _removeAttachment ? null : _existing?.attachment;
      var attachmentDocumentId =
          _removeAttachment ? null : _existing?.attachmentDocumentId;

      final pending = _pendingDocument;
      if (pending != null) {
        await ref.read(appStateProvider.notifier).addDocument(pending);
        createdDocument = pending;
        attachment = pending.name;
        attachmentDocumentId = pending.id;
      }

      final transaction = MoneyTransaction(
        id: _transactionId,
        title: _title.text.trim(),
        category: category.name,
        categoryId: category.id,
        amount: amount,
        currency: _currency,
        date: _date,
        paymentMethod: _payment,
        type: _type,
        description: _description.text.trim(),
        attachment: attachment,
        attachmentDocumentId: attachmentDocumentId,
        createdAt: _existing?.createdAt ?? DateTime.now(),
      );

      final notifier = ref.read(appStateProvider.notifier);
      if (_existing != null) {
        await notifier.updatePersonalTransaction(transaction);
      } else {
        await notifier.addPersonalTransaction(transaction);
      }

      if (!mounted) return;
      setState(() => _loading = false);
      context.pop();
    } on AppDataException catch (error) {
      await _rollbackDocument(createdDocument);
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.message;
        });
      }
    } catch (error) {
      await _rollbackDocument(createdDocument);
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not save the transaction: $error';
        });
      }
    }
  }

  Future<void> _rollbackDocument(AppDocument? document) async {
    if (document == null) return;
    try {
      await ref.read(appStateProvider.notifier).deleteDocument(document.id);
    } catch (_) {
      // The transaction failed to save; leaving a stray document is harmless
      // and less destructive than masking the original error.
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final categories = _categoriesFor(state);
    final selectedCategoryId = _effectiveCategoryId(categories);
    final existingAttachment = _removeAttachment ? null : _existing?.attachment;
    final attachmentName = _pendingDocument?.name ?? existingAttachment;
    final hasAttachment = attachmentName != null;
    final compact = context.isCompact;
    final baseCurrency = state.settings.baseCurrency;

    if (widget.transactionId != null && _existing == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Transaction')),
        body: MuallimEmptyState(
          icon: Icons.search_off,
          title: 'Transaction not found',
          message: 'This transaction may have been deleted or archived.',
          actionLabel: 'Go back',
          onAction: () => context.pop(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.transactionId != null
              ? 'Edit Transaction'
              : _type == TransactionType.income
                  ? 'Add Income'
                  : 'Add Expense',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppBreakpoints.maxNarrowWidth),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null) ...[
                      _ErrorBanner(message: _error!),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    MuallimCard(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<TransactionType>(
                            key: ValueKey('type-${_type.name}'),
                            initialValue: _type,
                            decoration: const InputDecoration(labelText: 'Transaction Type'),
                            items: TransactionType.values
                                .map(
                                  (type) => DropdownMenuItem(
                                    value: type,
                                    child: Text(
                                      type == TransactionType.income ? 'Income' : 'Expense',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: _loading ? null : _onTypeChanged,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TextFormField(
                            controller: _title,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(labelText: 'Title'),
                            validator: (value) => AppValidators.required(value, 'Title'),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _pair(
                            compact,
                            TextFormField(
                              controller: _amount,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(labelText: 'Amount'),
                              validator: AppValidators.amount,
                            ),
                            DropdownButtonFormField<String>(
                              key: ValueKey('currency-$_currency'),
                              initialValue: _currency,
                              decoration: const InputDecoration(labelText: 'Currency'),
                              items: state.currencies
                                  .map((currency) => DropdownMenuItem(
                                        value: currency,
                                        child: Text(currency),
                                      ))
                                  .toList(),
                              onChanged: _loading
                                  ? null
                                  : (value) => setState(() => _currency = value ?? baseCurrency),
                            ),
                          ),
                          if (_currency != baseCurrency) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'This amount is converted to $baseCurrency using the exchange '
                              'rate configured in Settings → Exchange Rates.',
                              style: const TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          if (categories.isEmpty)
                            _MissingCategoriesNotice(
                              type: _type,
                              onManage: () {
                                Navigator.of(context).pop();
                                context.push('/personal/categories');
                              },
                            )
                          else
                            DropdownButtonFormField<String>(
                              key: ValueKey('category-${_type.name}-$selectedCategoryId'),
                              initialValue: selectedCategoryId,
                              decoration: const InputDecoration(labelText: 'Category'),
                              items: categories
                                  .map(
                                    (category) => DropdownMenuItem(
                                      value: category.id,
                                      child: Text(
                                        category.isArchived
                                            ? '${category.name} (archived)'
                                            : category.name,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _loading
                                  ? null
                                  : (value) => setState(() => _categoryId = value),
                            ),
                          const SizedBox(height: AppSpacing.lg),
                          _pair(
                            compact,
                            DropdownButtonFormField<String>(
                              key: ValueKey('payment-$_payment'),
                              initialValue: _payment,
                              decoration: const InputDecoration(labelText: 'Payment Method'),
                              items: _paymentMethods
                                  .map((method) => DropdownMenuItem(
                                        value: method,
                                        child: Text(method),
                                      ))
                                  .toList(),
                              onChanged: _loading
                                  ? null
                                  : (value) => setState(() => _payment = value ?? 'Cash'),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                              onTap: _loading ? null : _pickDate,
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Date',
                                  suffixIcon: Icon(Icons.calendar_today_outlined),
                                ),
                                child: Text(AppFormatters.date(_date)),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TextFormField(
                            controller: _description,
                            maxLines: 3,
                            decoration: const InputDecoration(labelText: 'Description (optional)'),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          Text(
                            'Receipt / document',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          if (hasAttachment)
                            _AttachmentTile(
                              fileName: attachmentName,
                              onPreview: _loading ? null : () => _previewAttachment(state),
                              onRemove: _loading ? null : _removeCurrentAttachment,
                            )
                          else
                            const Text(
                              'Attach a photo or PDF of the receipt to keep the record complete.',
                              style: TextStyle(color: AppColors.mutedText, fontSize: 12.5),
                            ),
                          const SizedBox(height: AppSpacing.md),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              onPressed: _loading ? null : _pickAttachment,
                              icon: const Icon(Icons.attach_file_rounded),
                              label: Text(hasAttachment ? 'Replace attachment' : 'Attach document'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    MuallimGoldButton(
                      label: widget.transactionId != null ? 'Save Changes' : 'Save Transaction',
                      icon: Icons.check_rounded,
                      isLoading: _loading,
                      onPressed: _loading ? null : _save,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: _loading ? null : () => context.pop(),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 10, 12, 31),
      helpText: 'Transaction date',
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Widget _pair(bool compact, Widget first, Widget second) {
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [first, const SizedBox(height: AppSpacing.lg), second],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: AppSpacing.lg),
        Expanded(child: second),
      ],
    );
  }

  static String _mimeType(String extension) {
    return switch (extension) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'txt' => 'text/plain',
      'csv' => 'text/csv',
      _ => 'application/octet-stream',
    };
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadiusSm),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 18),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.error, height: 1.4, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.fileName,
    this.onPreview,
    this.onRemove,
  });

  final String fileName;
  final VoidCallback? onPreview;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadiusSm),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Row(
        children: [
          const Icon(Icons.description_outlined, color: AppColors.primaryGold, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              fileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          IconButton(
            tooltip: 'Preview',
            onPressed: onPreview,
            icon: const Icon(Icons.visibility_outlined, size: 19),
          ),
          IconButton(
            tooltip: 'Remove',
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded, size: 19, color: AppColors.error),
          ),
        ],
      ),
    );
  }
}

class _MissingCategoriesNotice extends StatelessWidget {
  const _MissingCategoriesNotice({required this.type, required this.onManage});

  final TransactionType type;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadiusSm),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No ${type == TransactionType.income ? 'income' : 'expense'} categories yet.',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 4),
          const Text(
            'Create a category before saving this transaction.',
            style: TextStyle(color: AppColors.mutedText, fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: onManage,
            icon: const Icon(Icons.category_outlined, size: 18),
            label: const Text('Manage categories'),
          ),
        ],
      ),
    );
  }
}
