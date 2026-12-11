import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../data/services/document_service.dart';
import '../../../../data/services/financial_calculator.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_states.dart';
import '../../widgets/trading_helpers.dart';

class VehicleExpensesScreen extends ConsumerStatefulWidget {
  const VehicleExpensesScreen({super.key, this.carId, this.vehicleId});
  final String? carId;
  final String? vehicleId;

  @override
  ConsumerState<VehicleExpensesScreen> createState() =>
      _VehicleExpensesScreenState();
}

class _VehicleExpensesScreenState extends ConsumerState<VehicleExpensesScreen> {
  String? _vehicleFilter;

  String? get _fixedVehicleId => widget.vehicleId ?? widget.carId;

  @override
  void initState() {
    super.initState();
    _vehicleFilter = _fixedVehicleId;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final baseCurrency = state.settings.baseCurrency;
    final vehicles = state.vehicles;
    final selectedVehicle = vehicles
        .where((vehicle) => vehicle.id == _vehicleFilter)
        .firstOrNull;

    final expenses = state.vehicleExpenses
        .where((expense) =>
            _vehicleFilter == null || expense.vehicleId == _vehicleFilter)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final totalBase = expenses.fold<double>(
      0,
      (sum, expense) => sum + FinancialCalculator.vehicleExpense(state, expense),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          selectedVehicle == null
              ? 'Vehicle Expenses'
              : '${selectedVehicle.make} ${selectedVehicle.model} expenses',
        ),
        actions: [
          IconButton(
            tooltip: 'Add expense',
            onPressed: vehicles.isEmpty ? null : () => _openForm(context, state),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Expenses total',
                        style: TextStyle(color: AppColors.mutedText),
                      ),
                    ),
                    Text(
                      AppFormatters.currency(totalBase, currency: baseCurrency),
                      style: const TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${expenses.length} record${expenses.length == 1 ? '' : 's'} · normalised to $baseCurrency',
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                ),
                if (_fixedVehicleId == null) ...[
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String?>(
                    initialValue: _vehicleFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Vehicle'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All vehicles'),
                      ),
                      ...vehicles.map(
                        (vehicle) => DropdownMenuItem<String?>(
                          value: vehicle.id,
                          child: Text(
                            '${vehicle.title} · ${vehicle.chassisNumber}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) => setState(() => _vehicleFilter = value),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (vehicles.isEmpty)
            const MuallimEmptyState(
              icon: Icons.directions_car_outlined,
              title: 'No vehicles yet',
              message: 'Add a vehicle before recording expenses against it.',
            )
          else if (expenses.isEmpty)
            MuallimEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No expenses',
              message: _vehicleFilter == null
                  ? 'Record your first vehicle expense to track the true cost of each car.'
                  : 'No expenses have been recorded for this vehicle yet.',
              actionLabel: 'Add expense',
              onAction: () => _openForm(context, state),
            )
          else
            ...expenses.map(
              (expense) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _expenseCard(context, state, expense, baseCurrency),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _expenseCard(
    BuildContext context,
    AppState state,
    VehicleExpense expense,
    String baseCurrency,
  ) {
    final vehicle = state.vehicles
        .where((item) => item.id == expense.vehicleId)
        .firstOrNull;
    final receipt = documentById(state.documents, expense.receiptDocumentId);
    return MuallimCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.receipt_long_outlined, color: AppColors.error, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(expense.category, style: const TextStyle(fontWeight: FontWeight.w700)),
                if (expense.description.trim().isNotEmpty)
                  Text(
                    expense.description,
                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                const SizedBox(height: 3),
                Text(
                  '${_fixedVehicleId == null && vehicle != null ? '${vehicle.title} · ' : ''}'
                  '${AppFormatters.date(expense.date)} · ${expense.paymentMethod}',
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                ),
                if (expense.notes.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      expense.notes,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                AppFormatters.currency(expense.amount, currency: expense.currency),
                style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700),
              ),
              Text(
                AppFormatters.currency(
                  FinancialCalculator.vehicleExpense(state, expense),
                  currency: baseCurrency,
                ),
                style: const TextStyle(color: AppColors.mutedText, fontSize: 10.5),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (receipt != null)
                    IconButton(
                      tooltip: 'Preview receipt',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => DocumentService.preview(context, receipt),
                      icon: const Icon(Icons.attachment_outlined, size: 18),
                    ),
                  IconButton(
                    tooltip: 'Edit expense',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openForm(context, state, existing: expense),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Delete expense',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _delete(context, expense),
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openForm(
    BuildContext context,
    AppState state, {
    VehicleExpense? existing,
  }) async {
    if (state.vehicles.isEmpty) return;
    final result = await showDialog<_ExpenseResult>(
      context: context,
      builder: (_) => _ExpenseDialog(
        vehicles: state.vehicles,
        initial: existing,
        initialVehicleId: _fixedVehicleId ?? _vehicleFilter,
      ),
    );
    if (result == null) return;

    final expenseId = existing?.id ?? const Uuid().v4();
    try {
      String? receiptDocumentId = existing?.receiptDocumentId;
      String? receiptName = existing?.receipt;
      if (result.receiptBytes != null && result.receiptName != null) {
        final document = buildLinkedDocument(
          name: result.receiptName!,
          bytes: result.receiptBytes!,
          category: 'Vehicle Expense Receipts',
          entityType: 'vehicleExpense',
          entityId: expenseId,
        );
        await ref.read(appStateProvider.notifier).addDocument(document);
        receiptDocumentId = document.id;
        receiptName = result.receiptName;
      } else if (result.removeReceipt) {
        receiptDocumentId = null;
        receiptName = null;
      }

      final expense = VehicleExpense(
        id: expenseId,
        vehicleId: result.vehicleId,
        category: result.category,
        description: result.description,
        amount: result.amount,
        currency: result.currency,
        date: result.date,
        paymentMethod: result.paymentMethod,
        notes: result.notes,
        receipt: receiptName,
        receiptDocumentId: receiptDocumentId,
        exchangeRate: existing?.exchangeRate ?? 1,
        baseCurrency: existing?.baseCurrency ?? state.settings.baseCurrency,
        baseAmount: existing?.baseAmount,
        createdAt: existing?.createdAt,
        updatedAt: DateTime.now(),
      );
      final notifier = ref.read(appStateProvider.notifier);
      if (existing == null) {
        await notifier.addVehicleExpense(expense);
      } else {
        await notifier.updateVehicleExpense(expense);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(existing == null ? 'Expense added.' : 'Expense updated.'),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) showTradingError(context, error);
    }
  }

  Future<void> _delete(BuildContext context, VehicleExpense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text(
          'Delete "${expense.description.isEmpty ? expense.category : expense.description}" '
          '(${AppFormatters.currency(expense.amount, currency: expense.currency)})? '
          'It will be archived and removed from vehicle totals.',
        ),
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
      await ref.read(appStateProvider.notifier).deleteVehicleExpense(expense.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Expense deleted.')),
        );
      }
    } catch (error) {
      if (context.mounted) showTradingError(context, error);
    }
  }
}

class _ExpenseResult {
  const _ExpenseResult({
    required this.vehicleId,
    required this.category,
    required this.description,
    required this.amount,
    required this.currency,
    required this.date,
    required this.paymentMethod,
    required this.notes,
    required this.removeReceipt,
    this.receiptName,
    this.receiptBytes,
  });

  final String vehicleId;
  final String category;
  final String description;
  final double amount;
  final String currency;
  final DateTime date;
  final String paymentMethod;
  final String notes;
  final bool removeReceipt;
  final String? receiptName;
  final List<int>? receiptBytes;
}

class _ExpenseDialog extends StatefulWidget {
  const _ExpenseDialog({
    required this.vehicles,
    required this.initial,
    required this.initialVehicleId,
  });

  final List<Vehicle> vehicles;
  final VehicleExpense? initial;
  final String? initialVehicleId;

  @override
  State<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<_ExpenseDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _description;
  late final TextEditingController _amount;
  late final TextEditingController _notes;
  late String _vehicleId;
  late String _category;
  late String _currency;
  late String _paymentMethod;
  late DateTime _date;
  PlatformFile? _pickedFile;
  bool _removeReceipt = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _description = TextEditingController(text: initial?.description ?? '');
    _amount = TextEditingController(
      text: initial == null ? '' : inputAmount(initial.amount),
    );
    _notes = TextEditingController(text: initial?.notes ?? '');
    _vehicleId = initial?.vehicleId ??
        (widget.initialVehicleId != null &&
                widget.vehicles.any((v) => v.id == widget.initialVehicleId)
            ? widget.initialVehicleId!
            : widget.vehicles.first.id);
    _category = initial != null && kVehicleExpenseCategories.contains(initial.category)
        ? initial.category
        : kVehicleExpenseCategories.first;
    _currency = initial != null && kTradingCurrencies.contains(initial.currency)
        ? initial.currency
        : 'USD';
    _paymentMethod = initial != null && kPaymentMethods.contains(initial.paymentMethod)
        ? initial.paymentMethod
        : 'Bank Transfer';
    _date = initial?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    for (final controller in [_description, _amount, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1990),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickReceipt() async {
    try {
      final result = await FilePicker.platform.pickFiles(withData: true);
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.bytes == null) {
        throw const AppDataException('The selected file could not be read.');
      }
      if (file.bytes!.length > 20 * 1024 * 1024) {
        throw const AppDataException('Files must be 20 MB or smaller.');
      }
      setState(() {
        _pickedFile = file;
        _removeReceipt = false;
      });
    } catch (error) {
      if (mounted) showTradingError(context, error);
    }
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      _ExpenseResult(
        vehicleId: _vehicleId,
        category: _category,
        description: _description.text.trim(),
        amount: parseAmountInput(_amount.text),
        currency: _currency,
        date: _date,
        paymentMethod: _paymentMethod,
        notes: _notes.text.trim(),
        removeReceipt: _removeReceipt,
        receiptName: _pickedFile?.name,
        receiptBytes: _pickedFile?.bytes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existingReceipt = widget.initial?.receipt;
    final receiptLabel = _pickedFile != null
        ? _pickedFile!.name
        : (_removeReceipt ? null : existingReceipt);
    return AlertDialog(
      title: Text(widget.initial == null ? 'Add vehicle expense' : 'Edit vehicle expense'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _vehicleId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Vehicle'),
                  items: widget.vehicles
                      .map(
                        (vehicle) => DropdownMenuItem(
                          value: vehicle.id,
                          child: Text(
                            '${vehicle.title} · ${vehicle.chassisNumber}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _vehicleId = value ?? _vehicleId),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: kVehicleExpenseCategories
                      .map((category) => DropdownMenuItem(value: category, child: Text(category)))
                      .toList(),
                  onChanged: (value) => setState(() => _category = value ?? _category),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount'),
                  validator: requiredAmountValidator,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _currency,
                        decoration: const InputDecoration(labelText: 'Currency'),
                        items: kTradingCurrencies
                            .map((currency) => DropdownMenuItem(value: currency, child: Text(currency)))
                            .toList(),
                        onChanged: (value) => setState(() => _currency = value ?? _currency),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _paymentMethod,
                        decoration: const InputDecoration(labelText: 'Payment method'),
                        items: kPaymentMethods
                            .map((method) => DropdownMenuItem(value: method, child: Text(method)))
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _paymentMethod = value ?? _paymentMethod),
                      ),
                    ),
                  ],
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Expense date'),
                  subtitle: Text(AppFormatters.date(_date)),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: _pickDate,
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        receiptLabel == null
                            ? 'No receipt attached'
                            : 'Receipt: $receiptLabel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _pickReceipt,
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: Text(receiptLabel == null ? 'Upload' : 'Replace'),
                    ),
                    if (receiptLabel != null)
                      IconButton(
                        tooltip: 'Remove receipt',
                        onPressed: () => setState(() {
                          _pickedFile = null;
                          _removeReceipt = true;
                        }),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                  ],
                ),
                TextFormField(
                  controller: _notes,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.initial == null ? 'Add expense' : 'Save changes'),
        ),
      ],
    );
  }
}
