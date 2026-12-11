import 'package:file_picker/file_picker.dart';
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
import '../../../../data/services/document_service.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';
import '../../widgets/trading_helpers.dart';

class AddCarScreen extends ConsumerStatefulWidget {
  const AddCarScreen({super.key, this.carId});
  final String? carId;
  @override
  ConsumerState<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends ConsumerState<AddCarScreen> {
  final _form = GlobalKey<FormState>();
  late final String _vehicleId;
  Vehicle? _existing;

  final _make = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _chassis = TextEditingController();
  final _purchasePrice = TextEditingController();
  final _auctionFees = TextEditingController();
  final _japanTransport = TextEditingController();
  final _exportFees = TextEditingController();
  final _shippingCost = TextEditingController();
  final _customs = TextEditingController();
  final _clearance = TextEditingController();
  final _irelandTransport = TextEditingController();
  final _otherCosts = TextEditingController();
  final _containerNumber = TextEditingController();
  final _notes = TextEditingController();

  String _currency = 'USD';
  String _status = 'Purchased';
  DateTime _purchaseDate = DateTime.now();
  String? _photoDocumentId;
  String? _imageUrl;
  bool _saving = false;
  bool _uploadingPhoto = false;

  List<TextEditingController> get _costControllers => [
        _purchasePrice,
        _auctionFees,
        _japanTransport,
        _exportFees,
        _shippingCost,
        _customs,
        _clearance,
        _irelandTransport,
        _otherCosts,
      ];

  @override
  void initState() {
    super.initState();
    _vehicleId = widget.carId ?? const Uuid().v4();
    final existing = ref
        .read(appStateProvider)
        .vehicles
        .where((vehicle) => vehicle.id == _vehicleId)
        .firstOrNull;
    _existing = existing;

    if (existing != null) {
      _make.text = existing.make;
      _model.text = existing.model;
      _year.text = '${existing.year}';
      _chassis.text = existing.chassisNumber;
      _purchasePrice.text = inputAmount(existing.purchasePrice);
      _auctionFees.text = inputAmount(existing.auctionFees);
      _japanTransport.text = inputAmount(existing.japanTransport);
      _exportFees.text = inputAmount(existing.exportFees);
      _shippingCost.text = inputAmount(existing.shippingCost);
      _customs.text = inputAmount(existing.customs);
      _clearance.text = inputAmount(existing.clearance);
      _irelandTransport.text = inputAmount(existing.irelandTransport);
      _otherCosts.text = inputAmount(existing.otherCosts);
      _containerNumber.text = existing.containerNumber;
      _notes.text = existing.notes;
      _currency = existing.currency;
      _status = existing.status;
      _purchaseDate = existing.purchaseDate;
      _photoDocumentId = existing.photoDocumentId;
      _imageUrl = existing.imageUrl;
    }

    for (final controller in _costControllers) {
      controller.addListener(_recalculate);
    }
  }

  void _recalculate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final controller in [
      ..._costControllers,
      _make,
      _model,
      _year,
      _chassis,
      _containerNumber,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  double _amount(TextEditingController controller, double fallback) =>
      parseAmountInput(controller.text, fallback: fallback);

  double get _totalCost =>
      _amount(_purchasePrice, _existing?.purchasePrice ?? 0) +
      _amount(_auctionFees, _existing?.auctionFees ?? 0) +
      _amount(_japanTransport, _existing?.japanTransport ?? 0) +
      _amount(_exportFees, _existing?.exportFees ?? 0) +
      _amount(_shippingCost, _existing?.shippingCost ?? 0) +
      _amount(_customs, _existing?.customs ?? 0) +
      _amount(_clearance, _existing?.clearance ?? 0) +
      _amount(_irelandTransport, _existing?.irelandTransport ?? 0) +
      _amount(_otherCosts, _existing?.otherCosts ?? 0);

  Future<void> _pickPhoto() async {
    setState(() => _uploadingPhoto = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        throw const AppDataException('The selected image could not be read.');
      }
      if (bytes.length > 20 * 1024 * 1024) {
        throw const AppDataException('Files must be 20 MB or smaller.');
      }
      final document = buildLinkedDocument(
        name: file.name,
        bytes: bytes,
        category: 'Vehicle Photos',
        entityType: 'vehicle',
        entityId: _vehicleId,
      );
      await ref.read(appStateProvider.notifier).addDocument(document);
      if (!mounted) return;
      setState(() => _photoDocumentId = document.id);
    } catch (error) {
      if (mounted) showTradingError(context, error);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _removePhoto() {
    setState(() {
      _photoDocumentId = null;
      _imageUrl = null;
    });
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_purchaseDate.isAfter(DateTime.now().add(const Duration(days: 1)))) {
      showTradingError(context, 'The purchase date cannot be in the future.');
      return;
    }
    setState(() => _saving = true);
    try {
      final state = ref.read(appStateProvider);
      final existing = _existing;
      final vehicle = Vehicle(
        id: _vehicleId,
        make: _make.text.trim(),
        model: _model.text.trim(),
        year: int.tryParse(_year.text.trim()) ?? existing?.year ?? DateTime.now().year,
        chassisNumber: _chassis.text.trim(),
        purchasePrice: _amount(_purchasePrice, existing?.purchasePrice ?? 0),
        currency: _currency,
        auctionFees: _amount(_auctionFees, existing?.auctionFees ?? 0),
        japanTransport: _amount(_japanTransport, existing?.japanTransport ?? 0),
        exportFees: _amount(_exportFees, existing?.exportFees ?? 0),
        shippingCost: _amount(_shippingCost, existing?.shippingCost ?? 0),
        customs: _amount(_customs, existing?.customs ?? 0),
        clearance: _amount(_clearance, existing?.clearance ?? 0),
        irelandTransport: _amount(_irelandTransport, existing?.irelandTransport ?? 0),
        otherCosts: _amount(_otherCosts, existing?.otherCosts ?? 0),
        status: _status,
        containerNumber: _containerNumber.text.trim(),
        purchaseDate: _purchaseDate,
        sellingPrice: existing?.sellingPrice,
        sellingDate: existing?.sellingDate,
        buyerName: existing?.buyerName ?? '',
        buyerContact: existing?.buyerContact ?? '',
        paymentStatus: existing?.paymentStatus ?? '',
        salePaymentMethod: existing?.salePaymentMethod ?? '',
        saleNotes: existing?.saleNotes ?? '',
        imageUrl: _imageUrl,
        photoDocumentId: _photoDocumentId,
        notes: _notes.text.trim(),
        exchangeRate: existing?.exchangeRate ?? 1,
        baseCurrency: existing?.baseCurrency ?? state.settings.baseCurrency,
        baseTotalCost: existing?.baseTotalCost,
        createdAt: existing?.createdAt,
        updatedAt: DateTime.now(),
      );
      final notifier = ref.read(appStateProvider.notifier);
      if (existing != null) {
        await notifier.updateVehicle(vehicle);
      } else {
        await notifier.addVehicle(vehicle);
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

  Future<void> _pickPurchaseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _purchaseDate,
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _purchaseDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final baseCurrency = state.settings.baseCurrency;
    final rate = ref
        .read(appStateProvider.notifier)
        .rateToBase(_currency, date: _purchaseDate);
    final baseTotal = rate == null ? null : _totalCost * rate;
    final isEditing = widget.carId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Vehicle' : 'Add New Vehicle'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section(
                'Vehicle identity',
                [
                  TextFormField(
                    controller: _make,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Make'),
                    validator: (v) => AppValidators.required(v, 'Make'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _model,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Model'),
                    validator: (v) => AppValidators.required(v, 'Model'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _year,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Year'),
                          validator: (value) {
                            final year = int.tryParse((value ?? '').trim());
                            if (year == null) return 'Enter a valid year';
                            if (year < 1950 || year > DateTime.now().year + 1) {
                              return 'Year looks invalid';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _currency,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Currency'),
                          items: kTradingCurrencies
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (value) => setState(() => _currency = value ?? 'USD'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _chassis,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(labelText: 'Chassis Number'),
                    validator: (v) => AppValidators.required(v, 'Chassis Number'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _containerNumber,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Container Number',
                      helperText: 'Optional — assigning a container also links it from the container screen.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: kVehicleStatuses
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (value) => setState(() => _status = value ?? 'Purchased'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Purchase Date'),
                    subtitle: Text(AppFormatters.date(_purchaseDate)),
                    trailing: const Icon(Icons.calendar_today_outlined),
                    onTap: _pickPurchaseDate,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _section(
                'Vehicle photo',
                [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadiusSm),
                    child: SizedBox(height: 190, width: double.infinity, child: _photoPreview(state.documents)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _uploadingPhoto ? null : _pickPhoto,
                        icon: _uploadingPhoto
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.upload_file_outlined),
                        label: Text(_photoDocumentId == null ? 'Upload photo' : 'Replace photo'),
                      ),
                      if (_photoDocumentId != null)
                        OutlinedButton.icon(
                          onPressed: () {
                            final document =
                                documentById(state.documents, _photoDocumentId);
                            if (document != null) {
                              DocumentService.preview(context, document);
                            }
                          },
                          icon: const Icon(Icons.visibility_outlined),
                          label: const Text('Preview'),
                        ),
                      if (_photoDocumentId != null || _imageUrl != null)
                        TextButton.icon(
                          onPressed: _removePhoto,
                          icon: const Icon(Icons.delete_outline, color: AppColors.error),
                          label: const Text(
                            'Remove',
                            style: TextStyle(color: AppColors.error),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _section(
                'Purchase costs',
                [
                  TextFormField(
                    controller: _purchasePrice,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Purchase Price'),
                    validator: requiredAmountValidator,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _costField('Auction Fees', _auctionFees),
                  _costField('Japan Transport', _japanTransport),
                  _costField('Export Fees', _exportFees),
                  _costField('Shipping Cost', _shippingCost),
                  _costField('Customs', _customs),
                  _costField('Clearance', _clearance),
                  _costField('Ireland Transport', _irelandTransport),
                  _costField('Other Costs', _otherCosts),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              MuallimCard(
                gradient: AppColors.goldSoftGradient,
                borderColor: AppColors.primaryGold.withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total cost (live)',
                      style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppFormatters.currency(_totalCost, currency: _currency),
                      style: const TextStyle(
                        color: AppColors.primaryGold,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (_currency != baseCurrency) ...[
                      const SizedBox(height: 4),
                      Text(
                        baseTotal == null
                            ? 'No $baseCurrency exchange rate configured for $_currency.'
                            : '≈ ${AppFormatters.currency(baseTotal, currency: baseCurrency)} in $baseCurrency',
                        style: TextStyle(
                          color: baseTotal == null ? AppColors.error : AppColors.mutedText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _section(
                'Notes',
                [
                  TextFormField(
                    controller: _notes,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Internal notes'),
                  ),
                ],
              ),
              if (isEditing && _existing?.sellingPrice != null) ...[
                const SizedBox(height: AppSpacing.lg),
                MuallimCard(
                  variant: MuallimCardVariant.subtle,
                  child: Row(
                    children: [
                      const Icon(Icons.sell_outlined, color: AppColors.success),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Recorded sale: ${AppFormatters.currency(_existing!.sellingPrice!, currency: _existing!.currency)} '
                          'to ${_existing!.buyerName.isEmpty ? 'buyer' : _existing!.buyerName}. '
                          'Sale details are preserved when you edit this vehicle.',
                          style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              MuallimGoldButton(
                label: isEditing ? 'Save changes' : 'Add vehicle',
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
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.lg),
          ...children,
        ],
      ),
    );
  }

  Widget _costField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, prefixText: '$_currency '),
        validator: optionalAmountValidator,
      ),
    );
  }

  Widget _photoPreview(List<AppDocument> documents) {
    final document = documentById(documents, _photoDocumentId);
    final bytes = document == null ? null : DocumentService.bytesOf(document);
    if (bytes != null && (document?.isImage ?? false)) {
      return Image.memory(bytes, fit: BoxFit.cover);
    }
    if (_imageUrl != null && _imageUrl!.isNotEmpty) {
      return Image.network(
        _imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _photoPlaceholder(),
      );
    }
    return _photoPlaceholder();
  }

  Widget _photoPlaceholder() {
    return Container(
      color: AppColors.elevatedCard,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_a_photo_outlined, size: 34, color: AppColors.mutedText),
            SizedBox(height: 8),
            Text(
              'No photo attached',
              style: TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
