import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../data/services/document_service.dart';
import '../../../../data/services/financial_calculator.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_states.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';
import '../../widgets/trading_helpers.dart';

class CarDetailsScreen extends ConsumerWidget {
  const CarDetailsScreen({super.key, required this.carId});
  final String carId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final vehicle = state.vehicles.where((v) => v.id == carId).firstOrNull;
    if (vehicle == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const MuallimEmptyState(
          icon: Icons.directions_car_outlined,
          title: 'Vehicle not found',
          message: 'This vehicle record does not exist or has been deleted.',
        ),
      );
    }

    final baseCurrency = state.settings.baseCurrency;
    final container = state.containers
        .where(
          (c) =>
              c.vehicleIds.contains(vehicle.id) ||
              (vehicle.containerNumber.isNotEmpty &&
                  c.containerNumber.toLowerCase() ==
                      vehicle.containerNumber.toLowerCase()),
        )
        .firstOrNull;
    final expenses = state.vehicleExpenses
        .where((expense) => expense.vehicleId == vehicle.id)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final expenseTotalBase = expenses.fold<double>(
      0,
      (sum, expense) => sum + FinancialCalculator.vehicleExpense(state, expense),
    );
    final vehicleCost = FinancialCalculator.vehicleCost(state, vehicle);
    final saleBase = FinancialCalculator.vehicleSale(state, vehicle);
    final profitBase = FinancialCalculator.vehicleProfit(state, vehicle);
    final documents = state.documents
        .where(
          (document) =>
              document.linkedEntityType == 'vehicle' &&
              document.linkedEntityId == vehicle.id,
        )
        .toList();
    final photoDocument = documentById(state.documents, vehicle.photoDocumentId);

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(vehicle.title),
          actions: [
            IconButton(
              tooltip: 'Edit vehicle',
              onPressed: () =>
                  context.push('${AppRoutes.trading}/cars/add?id=${vehicle.id}'),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete vehicle',
              onPressed: () => _delete(context, ref, vehicle),
              icon: const Icon(Icons.delete_outline, color: AppColors.error),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Costs'),
              Tab(text: 'Sale'),
              Tab(text: 'Expenses'),
              Tab(text: 'Documents'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _overview(context, state, vehicle, container, baseCurrency, photoDocument),
            _costs(context, vehicle, expenses, expenseTotalBase, vehicleCost, baseCurrency),
            _sale(context, ref, vehicle, saleBase, profitBase, baseCurrency),
            _expenses(context, state, vehicle, expenses, expenseTotalBase, baseCurrency),
            _documents(context, documents),
          ],
        ),
      ),
    );
  }

  Widget _overview(
    BuildContext context,
    AppState state,
    Vehicle vehicle,
    ShippingContainer? container,
    String baseCurrency,
    AppDocument? photoDocument,
  ) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        GestureDetector(
          onTap: photoDocument == null
              ? null
              : () => DocumentService.preview(context, photoDocument),
          child: Stack(
            children: [
              VehiclePhoto(
                vehicle: vehicle,
                documents: state.documents,
                height: 230,
                borderRadius: AppSpacing.cardRadiusSm,
                iconSize: 56,
              ),
              if (photoDocument != null)
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.ink.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.visibility_outlined, size: 14, color: AppColors.primaryGold),
                        SizedBox(width: 5),
                        Text(
                          'Preview photo',
                          style: TextStyle(color: AppColors.primaryGold, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        MuallimCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      vehicle.title,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ),
                  MuallimStatusBadge(label: vehicle.status),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _row('Year', '${vehicle.year}'),
              _row('Chassis number', vehicle.chassisNumber),
              _row('Currency', vehicle.currency),
              _row('Purchase date', AppFormatters.date(vehicle.purchaseDate)),
              _row(
                'Total cost',
                AppFormatters.currency(vehicle.totalCost, currency: vehicle.currency),
              ),
              _row(
                'Total cost (base)',
                AppFormatters.currency(
                  FinancialCalculator.vehicleCost(state, vehicle),
                  currency: baseCurrency,
                ),
              ),
              if (vehicle.notes.trim().isNotEmpty) ...[
                const Divider(height: AppSpacing.xl),
                const Text(
                  'Notes',
                  style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(vehicle.notes),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        MuallimCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Shipment',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (container != null)
                    TextButton(
                      onPressed: () => context.push(
                        '${AppRoutes.trading}/containers/${container.id}',
                      ),
                      child: const Text('Open container'),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (container == null && vehicle.containerNumber.isEmpty)
                const Text(
                  'Not assigned to a container yet. Assign it from Container Management.',
                  style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                )
              else ...[
                if (container != null) ...[
                  _row('Container', container.containerNumber),
                  _row('Shipping company', container.shippingCompany),
                  _row(
                    'Route',
                    '${container.departurePort} → ${container.destinationPort}',
                  ),
                  _row('Status', container.status),
                  _row('ETA', AppFormatters.date(container.estimatedArrival)),
                  if (container.actualArrival != null)
                    _row('Actual arrival', AppFormatters.date(container.actualArrival!)),
                  const SizedBox(height: AppSpacing.md),
                  LinearProgressIndicator(
                    value: containerProgress(container.status),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    backgroundColor: AppColors.elevatedCard,
                    color: AppColors.primaryGold,
                  ),
                ] else
                  _row('Container number', vehicle.containerNumber),
              ],
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.push(
                      '${AppRoutes.trading}/cars/${vehicle.id}/expenses',
                    ),
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('Manage expenses'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _costs(
    BuildContext context,
    Vehicle vehicle,
    List<VehicleExpense> expenses,
    double expenseTotalBase,
    double vehicleCost,
    String baseCurrency,
  ) {
    final rows = [
      ('Purchase price', vehicle.purchasePrice),
      ('Auction fees', vehicle.auctionFees),
      ('Japan transport', vehicle.japanTransport),
      ('Export fees', vehicle.exportFees),
      ('Shipping cost', vehicle.shippingCost),
      ('Customs', vehicle.customs),
      ('Clearance', vehicle.clearance),
      ('Ireland transport', vehicle.irelandTransport),
      ('Other costs', vehicle.otherCosts),
    ];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        MuallimCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Vehicle cost breakdown',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final row in rows)
                _row(
                  row.$1,
                  AppFormatters.currency(row.$2, currency: vehicle.currency),
                ),
              const Divider(height: AppSpacing.xl),
              _row(
                'Total vehicle cost',
                AppFormatters.currency(vehicle.totalCost, currency: vehicle.currency),
                bold: true,
                valueColor: AppColors.primaryGold,
              ),
              if (vehicle.currency != baseCurrency)
                _row(
                  'Total in $baseCurrency',
                  AppFormatters.currency(vehicleCost, currency: baseCurrency),
                  bold: true,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        MuallimCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Additional expenses',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.md),
              if (expenses.isEmpty)
                const Text(
                  'No additional expenses recorded for this vehicle.',
                  style: TextStyle(color: AppColors.mutedText),
                )
              else ...[
                for (final expense in expenses.take(5))
                  _row(
                    expense.category,
                    AppFormatters.currency(expense.amount, currency: expense.currency),
                  ),
                if (expenses.length > 5)
                  _row('And ${expenses.length - 5} more', ''),
                const Divider(height: AppSpacing.xl),
                _row(
                  'Expenses total (base)',
                  AppFormatters.currency(expenseTotalBase, currency: baseCurrency),
                  bold: true,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () => context.push(
                  '${AppRoutes.trading}/cars/${vehicle.id}/expenses',
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add expense'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _sale(
    BuildContext context,
    WidgetRef ref,
    Vehicle vehicle,
    double saleBase,
    double profitBase,
    String baseCurrency,
  ) {
    final hasSale = vehicle.sellingPrice != null;
    return ListView(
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
                      'Sale details',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (hasSale) MuallimStatusBadge(label: vehicle.paymentStatus.isEmpty ? 'Sale recorded' : vehicle.paymentStatus),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (!hasSale)
                const Text(
                  'This vehicle has not been sold yet. Record the sale to calculate realized profit.',
                  style: TextStyle(color: AppColors.mutedText),
                )
              else ...[
                _row(
                  'Selling price',
                  AppFormatters.currency(vehicle.sellingPrice!, currency: vehicle.currency),
                ),
                _row(
                  'Selling price (base)',
                  AppFormatters.currency(saleBase, currency: baseCurrency),
                ),
                _row(
                  'Selling date',
                  vehicle.sellingDate == null
                      ? 'Not set'
                      : AppFormatters.date(vehicle.sellingDate!),
                ),
                _row('Buyer', vehicle.buyerName.isEmpty ? '—' : vehicle.buyerName),
                _row(
                  'Buyer contact',
                  vehicle.buyerContact.isEmpty ? '—' : vehicle.buyerContact,
                ),
                _row(
                  'Payment status',
                  vehicle.paymentStatus.isEmpty ? '—' : vehicle.paymentStatus,
                ),
                _row(
                  'Payment method',
                  vehicle.salePaymentMethod.isEmpty ? '—' : vehicle.salePaymentMethod,
                ),
                if (vehicle.saleNotes.trim().isNotEmpty) ...[
                  const Divider(height: AppSpacing.xl),
                  _row('Sale notes', vehicle.saleNotes),
                ],
                const Divider(height: AppSpacing.xl),
                _row(
                  'Profit (base)',
                  AppFormatters.currency(profitBase, currency: baseCurrency),
                  bold: true,
                  valueColor: profitBase >= 0 ? AppColors.success : AppColors.error,
                ),
                _row(
                  'Profit (${vehicle.currency})',
                  AppFormatters.currency(vehicle.profit ?? 0, currency: vehicle.currency),
                  bold: true,
                  valueColor: (vehicle.profit ?? 0) >= 0
                      ? AppColors.success
                      : AppColors.error,
                ),
                _row(
                  'Profit margin',
                  vehicle.profitMargin == null
                      ? '—'
                      : '${vehicle.profitMargin!.toStringAsFixed(1)}%',
                  bold: true,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton.icon(
                onPressed: () => _recordSale(context, ref, vehicle),
                icon: Icon(hasSale ? Icons.edit_outlined : Icons.sell_outlined),
                label: Text(hasSale ? 'Update sale details' : 'Record sale'),
              ),
            ],
          ),
        ),
        if (hasSale) ...[
          const SizedBox(height: AppSpacing.lg),
          MuallimCard(
            variant: MuallimCardVariant.subtle,
            child: Row(
              children: [
                Icon(
                  profitBase >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                  color: profitBase >= 0 ? AppColors.success : AppColors.error,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    profitBase >= 0
                        ? 'This vehicle is profitable in $baseCurrency after all recorded costs.'
                        : 'This vehicle is currently below cost in $baseCurrency.',
                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _expenses(
    BuildContext context,
    AppState state,
    Vehicle vehicle,
    List<VehicleExpense> expenses,
    double expenseTotalBase,
    String baseCurrency,
  ) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${expenses.length} expense${expenses.length == 1 ? '' : 's'} · '
                '${AppFormatters.currency(expenseTotalBase, currency: baseCurrency)}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            TextButton.icon(
              onPressed: () => context.push(
                '${AppRoutes.trading}/cars/${vehicle.id}/expenses',
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Manage'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (expenses.isEmpty)
          MuallimEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No expenses',
            message: 'Add fuel, repairs, registration or other costs against this vehicle.',
            actionLabel: 'Add expense',
            onAction: () => context.push(
              '${AppRoutes.trading}/cars/${vehicle.id}/expenses',
            ),
          )
        else
          ...expenses.map(
            (expense) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: MuallimCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            expense.category,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${expense.description.isEmpty ? 'No description' : expense.description} · '
                            '${AppFormatters.date(expense.date)}',
                            style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          AppFormatters.currency(
                            expense.amount,
                            currency: expense.currency,
                          ),
                          style: const TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          AppFormatters.currency(
                            FinancialCalculator.vehicleExpense(state, expense),
                            currency: baseCurrency,
                          ),
                          style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _documents(BuildContext context, List<AppDocument> documents) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        const Text(
          'Attached documents',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.md),
        if (documents.isEmpty)
          const MuallimEmptyState(
            icon: Icons.description_outlined,
            title: 'No documents',
            message: 'Upload a photo from the edit screen to attach documents to this vehicle.',
          )
        else
          ...documents.map(
            (document) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: MuallimCard(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    document.isPdf
                        ? Icons.picture_as_pdf_outlined
                        : document.isImage
                            ? Icons.image_outlined
                            : Icons.description_outlined,
                    color: AppColors.primaryGold,
                  ),
                  title: Text(document.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    '${document.type} · ${document.size} · ${AppFormatters.date(document.date)}',
                    style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: 'Preview',
                        onPressed: () => DocumentService.preview(context, document),
                        icon: const Icon(Icons.visibility_outlined),
                      ),
                      IconButton(
                        tooltip: 'Save a copy',
                        onPressed: () => DocumentService.save(document, context: context),
                        icon: const Icon(Icons.download_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Future<void> _recordSale(BuildContext context, WidgetRef ref, Vehicle vehicle) async {
    final result = await showDialog<_SaleResult>(
      context: context,
      builder: (_) => _SaleDialog(vehicle: vehicle),
    );
    if (result == null) return;
    try {
      await ref.read(appStateProvider.notifier).recordVehicleSale(
            vehicleId: vehicle.id,
            sellingPrice: result.price,
            sellingDate: result.date,
            buyerName: result.buyerName,
            buyerContact: result.buyerContact,
            paymentStatus: result.paymentStatus,
            paymentMethod: result.paymentMethod,
            notes: result.notes,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vehicle sale recorded.')),
        );
      }
    } catch (error) {
      if (context.mounted) showTradingError(context, error);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Vehicle vehicle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete vehicle?'),
        content: Text(
          'Delete ${vehicle.title} (${vehicle.chassisNumber})? '
          'Vehicles with expenses or a container assignment cannot be deleted until those are removed.',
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
      await ref.read(appStateProvider.notifier).deleteVehicle(vehicle.id);
      if (context.mounted) context.pop();
    } catch (error) {
      if (context.mounted) showTradingError(context, error);
    }
  }

  Widget _row(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.mutedText)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaleResult {
  const _SaleResult({
    required this.price,
    required this.date,
    required this.buyerName,
    required this.buyerContact,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.notes,
  });

  final double price;
  final DateTime date;
  final String buyerName;
  final String buyerContact;
  final String paymentStatus;
  final String paymentMethod;
  final String notes;
}

class _SaleDialog extends StatefulWidget {
  const _SaleDialog({required this.vehicle});
  final Vehicle vehicle;

  @override
  State<_SaleDialog> createState() => _SaleDialogState();
}

class _SaleDialogState extends State<_SaleDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _price;
  late final TextEditingController _buyer;
  late final TextEditingController _contact;
  late final TextEditingController _notes;
  late DateTime _date;
  late String _paymentStatus;
  late String _paymentMethod;

  @override
  void initState() {
    super.initState();
    final vehicle = widget.vehicle;
    _price = TextEditingController(
      text: vehicle.sellingPrice == null ? '' : inputAmount(vehicle.sellingPrice!),
    );
    _buyer = TextEditingController(text: vehicle.buyerName);
    _contact = TextEditingController(text: vehicle.buyerContact);
    _notes = TextEditingController(text: vehicle.saleNotes);
    _date = vehicle.sellingDate ?? DateTime.now();
    _paymentStatus = kSalePaymentStatuses.contains(vehicle.paymentStatus)
        ? vehicle.paymentStatus
        : 'Paid';
    _paymentMethod = kPaymentMethods.contains(vehicle.salePaymentMethod)
        ? vehicle.salePaymentMethod
        : 'Bank Transfer';
  }

  @override
  void dispose() {
    for (final controller in [_price, _buyer, _contact, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      _SaleResult(
        price: parseAmountInput(_price.text),
        date: _date,
        buyerName: _buyer.text.trim(),
        buyerContact: _contact.text.trim(),
        paymentStatus: _paymentStatus,
        paymentMethod: _paymentMethod,
        notes: _notes.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Record sale'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Selling price',
                    prefixText: '${widget.vehicle.currency} ',
                  ),
                  validator: requiredAmountValidator,
                ),
                const SizedBox(height: AppSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Selling date'),
                  subtitle: Text(AppFormatters.date(_date)),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: _pickDate,
                ),
                TextFormField(
                  controller: _buyer,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Buyer name'),
                  validator: (value) => AppValidators.required(value, 'Buyer name'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _contact,
                  decoration: const InputDecoration(labelText: 'Buyer contact'),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _paymentStatus,
                  decoration: const InputDecoration(labelText: 'Payment status'),
                  items: kSalePaymentStatuses
                      .map((status) => DropdownMenuItem(value: status, child: Text(status)))
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _paymentStatus = value ?? _paymentStatus),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _paymentMethod,
                  decoration: const InputDecoration(labelText: 'Payment method'),
                  items: kPaymentMethods
                      .map((method) => DropdownMenuItem(value: method, child: Text(method)))
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _paymentMethod = value ?? _paymentMethod),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _notes,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Sale notes'),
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
        FilledButton(onPressed: _submit, child: const Text('Record sale')),
      ],
    );
  }
}
