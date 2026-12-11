import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';
import '../../widgets/trading_helpers.dart';

class AddContainerScreen extends ConsumerStatefulWidget {
  const AddContainerScreen({super.key, this.containerId});
  final String? containerId;
  @override
  ConsumerState<AddContainerScreen> createState() => _AddContainerScreenState();
}

class _AddContainerScreenState extends ConsumerState<AddContainerScreen> {
  final _form = GlobalKey<FormState>();
  late final String _containerId;
  ShippingContainer? _existing;

  final _number = TextEditingController();
  final _company = TextEditingController();
  final _departurePort = TextEditingController(text: 'Yokohama, Japan');
  final _destinationPort = TextEditingController(text: 'Dublin, Ireland');
  final _cost = TextEditingController();
  final _notes = TextEditingController();

  DateTime _departure = DateTime.now();
  DateTime _eta = DateTime.now().add(const Duration(days: 35));
  DateTime? _actualArrival;
  String _status = 'At Japan Port';
  String _currency = 'USD';
  final Set<String> _selectedVehicleIds = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _containerId = widget.containerId ?? const Uuid().v4();
    final existing = ref
        .read(appStateProvider)
        .containers
        .where((container) => container.id == _containerId)
        .firstOrNull;
    _existing = existing;
    if (existing != null) {
      _number.text = existing.containerNumber;
      _company.text = existing.shippingCompany;
      _departurePort.text = existing.departurePort;
      _destinationPort.text = existing.destinationPort;
      _cost.text = inputAmount(existing.containerCost);
      _notes.text = existing.notes;
      _departure = existing.departureDate;
      _eta = existing.estimatedArrival;
      _actualArrival = existing.actualArrival;
      _status = existing.status;
      _currency = existing.currency;
      _selectedVehicleIds.addAll(existing.vehicleIds);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _number,
      _company,
      _departurePort,
      _destinationPort,
      _cost,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate({
    required DateTime initial,
    required ValueChanged<DateTime> onPicked,
    DateTime? lastDate,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1990),
      lastDate: lastDate ?? DateTime(2035),
    );
    if (picked != null) onPicked(picked);
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_eta.isBefore(_departure)) {
      showTradingError(context, 'The estimated arrival cannot be before departure.');
      return;
    }
    if (_actualArrival != null && _actualArrival!.isBefore(_departure)) {
      showTradingError(context, 'The actual arrival cannot be before departure.');
      return;
    }

    setState(() => _saving = true);
    try {
      final state = ref.read(appStateProvider);
      final existing = _existing;
      final knownIds = state.vehicles.map((vehicle) => vehicle.id).toSet();
      // Preserve assignments to vehicles that are no longer in the active list
      // so editing a container never silently drops historical links.
      final preservedUnknown = existing?.vehicleIds
              .where((id) => !knownIds.contains(id))
              .toList() ??
          const <String>[];
      final vehicleIds = <String>{
        ..._selectedVehicleIds.where(knownIds.contains),
        ...preservedUnknown,
      }.toList();

      final container = ShippingContainer(
        id: _containerId,
        containerNumber: _number.text.trim().toUpperCase(),
        shippingCompany: _company.text.trim(),
        departurePort: _departurePort.text.trim(),
        destinationPort: _destinationPort.text.trim(),
        departureDate: _departure,
        estimatedArrival: _eta,
        actualArrival: _actualArrival,
        containerCost: parseAmountInput(_cost.text, fallback: existing?.containerCost ?? 0),
        currency: _currency,
        status: _status,
        vehicleIds: vehicleIds,
        notes: _notes.text.trim(),
        exchangeRate: existing?.exchangeRate ?? 1,
        baseCurrency: existing?.baseCurrency ?? state.settings.baseCurrency,
        createdAt: existing?.createdAt,
        updatedAt: DateTime.now(),
      );
      final notifier = ref.read(appStateProvider.notifier);
      if (existing != null) {
        await notifier.updateContainer(container);
      } else {
        await notifier.addContainer(container);
      }
      if (!mounted) return;
      context.pop();
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        showTradingError(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.containerId != null;
    final vehicles = ref.watch(appStateProvider).vehicles;
    final baseCurrency = ref.watch(appStateProvider).settings.baseCurrency;
    final rate = ref
        .read(appStateProvider.notifier)
        .rateToBase(_currency, date: _departure);
    final baseCost = rate == null ? null : parseAmountInput(_cost.text) * rate;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Container' : 'Add Container')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section('Shipment details', [
                TextFormField(
                  controller: _number,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Container Number'),
                  validator: (value) => AppValidators.required(value, 'Container Number'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _company,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Shipping Company'),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _departurePort,
                        decoration: const InputDecoration(labelText: 'Departure Port'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: _destinationPort,
                        decoration: const InputDecoration(labelText: 'Destination Port'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: kContainerStatuses
                      .map((status) => DropdownMenuItem(value: status, child: Text(status)))
                      .toList(),
                  onChanged: (value) => setState(() => _status = value ?? _status),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _currency,
                  decoration: const InputDecoration(labelText: 'Currency'),
                  items: kTradingCurrencies
                      .map((currency) => DropdownMenuItem(value: currency, child: Text(currency)))
                      .toList(),
                  onChanged: (value) => setState(() => _currency = value ?? _currency),
                ),
              ]),
              const SizedBox(height: AppSpacing.lg),
              _section('Dates', [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Departure date'),
                  subtitle: Text(AppFormatters.date(_departure)),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: () => _pickDate(
                    initial: _departure,
                    onPicked: (date) => setState(() => _departure = date),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Estimated arrival'),
                  subtitle: Text(AppFormatters.date(_eta)),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: () => _pickDate(
                    initial: _eta,
                    onPicked: (date) => setState(() => _eta = date),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Actual arrival'),
                  subtitle: Text(
                    _actualArrival == null ? 'Not arrived yet' : AppFormatters.date(_actualArrival!),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_actualArrival != null)
                        IconButton(
                          tooltip: 'Clear actual arrival',
                          onPressed: () => setState(() => _actualArrival = null),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      const Icon(Icons.calendar_today_outlined),
                    ],
                  ),
                  onTap: () => _pickDate(
                    initial: _actualArrival ?? DateTime.now(),
                    lastDate: DateTime.now(),
                    onPicked: (date) => setState(() => _actualArrival = date),
                  ),
                ),
              ]),
              const SizedBox(height: AppSpacing.lg),
              _section('Container cost', [
                TextFormField(
                  controller: _cost,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Container cost',
                    prefixText: '$_currency ',
                  ),
                  validator: optionalAmountValidator,
                ),
                if (_currency != baseCurrency) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    baseCost == null
                        ? 'No $baseCurrency exchange rate configured for $_currency.'
                        : '≈ ${AppFormatters.currency(baseCost, currency: baseCurrency)} in $baseCurrency',
                    style: TextStyle(
                      color: baseCost == null ? AppColors.error : AppColors.mutedText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ]),
              const SizedBox(height: AppSpacing.lg),
              _section('Vehicles in this container', [
                if (vehicles.isEmpty)
                  const Text(
                    'No vehicles registered yet. Add vehicles first, then assign them here.',
                    style: TextStyle(color: AppColors.mutedText),
                  )
                else ...[
                  Row(
                    children: [
                      Text(
                        '${_selectedVehicleIds.where((id) => vehicles.any((v) => v.id == id)).length} selected',
                        style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => setState(() {
                          _selectedVehicleIds
                            ..clear()
                            ..addAll(vehicles.map((vehicle) => vehicle.id));
                        }),
                        child: const Text('Select all'),
                      ),
                      TextButton(
                        onPressed: () => setState(_selectedVehicleIds.clear),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                  for (final vehicle in vehicles)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _selectedVehicleIds.contains(vehicle.id),
                      title: Text(vehicle.title),
                      subtitle: Text(
                        '${vehicle.chassisNumber} · ${vehicle.status}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: AppColors.mutedText),
                      ),
                      onChanged: (selected) => setState(() {
                        if (selected == true) {
                          _selectedVehicleIds.add(vehicle.id);
                        } else {
                          _selectedVehicleIds.remove(vehicle.id);
                        }
                      }),
                    ),
                ],
              ]),
              const SizedBox(height: AppSpacing.lg),
              _section('Notes', [
                TextFormField(
                  controller: _notes,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Shipping notes'),
                ),
              ]),
              const SizedBox(height: AppSpacing.xxl),
              MuallimGoldButton(
                label: isEditing ? 'Save container' : 'Create container',
                icon: Icons.check_rounded,
                isLoading: _saving,
                onPressed: _save,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return MuallimCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpacing.lg),
          ...children,
        ],
      ),
    );
  }
}
