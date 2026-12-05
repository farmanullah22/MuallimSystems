import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';

class AddCarScreen extends ConsumerStatefulWidget {
  const AddCarScreen({super.key, this.carId});
  final String? carId;
  @override
  ConsumerState<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends ConsumerState<AddCarScreen> {
  final _form = GlobalKey<FormState>();
  final _make = TextEditingController(); final _model = TextEditingController(); final _year = TextEditingController(); final _chassis = TextEditingController(); final _price = TextEditingController(); final _auction = TextEditingController(text: '0'); final _japan = TextEditingController(text: '0'); final _container = TextEditingController(); final _notes = TextEditingController();
  String _currency = 'USD'; String _status = 'Purchased'; DateTime _purchaseDate = DateTime.now(); DateTime _auctionDate = DateTime.now(); bool _loading = false;

  @override
  void initState() { super.initState(); final id = widget.carId; if (id != null) { final v = ref.read(appStateProvider).vehicles.where((x)=>x.id==id).firstOrNull; if (v != null) { _make.text=v.make; _model.text=v.model; _year.text='${v.year}'; _chassis.text=v.chassisNumber; _price.text=v.purchasePrice.toStringAsFixed(0); _auction.text=v.auctionFees.toStringAsFixed(0); _japan.text=v.japanTransport.toStringAsFixed(0); _container.text=v.containerNumber; _notes.text=v.notes; _currency=v.currency; _status=v.status; _purchaseDate=v.purchaseDate; } } }
  @override
  void dispose() { for (final c in [_make,_model,_year,_chassis,_price,_auction,_japan,_container,_notes]) { c.dispose(); } super.dispose(); }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(()=>_loading=true); await Future<void>.delayed(const Duration(milliseconds: 300));
    final v = Vehicle(id: widget.carId ?? const Uuid().v4(), make: _make.text.trim(), model: _model.text.trim(), year: int.tryParse(_year.text) ?? DateTime.now().year, chassisNumber: _chassis.text.trim(), purchasePrice: double.tryParse(_price.text) ?? 0, currency: _currency, auctionFees: double.tryParse(_auction.text) ?? 0, japanTransport: double.tryParse(_japan.text) ?? 0, exportFees: 0, shippingCost: 0, customs: 0, clearance: 0, irelandTransport: 0, otherCosts: 0, status: _status, containerNumber: _container.text.trim(), purchaseDate: _purchaseDate, notes: _notes.text.trim(), imageUrl: 'https://images.unsplash.com/photo-1494976388531-d1058494cdd8?w=1200');
    final n = ref.read(appStateProvider.notifier); widget.carId != null ? n.updateVehicle(v) : n.addVehicle(v);
    if (!mounted) return; context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text(widget.carId != null ? 'Edit Car' : 'Add New Car')), body: SingleChildScrollView(padding: const EdgeInsets.all(AppSpacing.screenPadding), child: Form(key: _form, child: Column(children: [
      TextFormField(controller: _make, decoration: const InputDecoration(labelText: 'Vehicle Make'), validator: (v)=>AppValidators.required(v,'Make')),
      const SizedBox(height:12), TextFormField(controller: _model, decoration: const InputDecoration(labelText: 'Vehicle Model'), validator: (v)=>AppValidators.required(v,'Model')),
      const SizedBox(height:12), TextFormField(controller: _year, decoration: const InputDecoration(labelText: 'Manufacturing Year'), keyboardType: TextInputType.number),
      const SizedBox(height:12), TextFormField(controller: _chassis, decoration: const InputDecoration(labelText: 'Chassis Number'), validator: (v)=>AppValidators.required(v,'Chassis Number')),
      const SizedBox(height:12), ListTile(contentPadding: EdgeInsets.zero, title: const Text('Auction Date'), subtitle: Text('${_auctionDate.day}/${_auctionDate.month}/${_auctionDate.year}'), trailing: const Icon(Icons.calendar_today_outlined), onTap: () async { final d = await showDatePicker(context: context, initialDate: _auctionDate, firstDate: DateTime(2000), lastDate: DateTime(2035)); if (d!=null) setState(()=>_auctionDate=d);}),
      ListTile(contentPadding: EdgeInsets.zero, title: const Text('Purchase Date'), subtitle: Text('${_purchaseDate.day}/${_purchaseDate.month}/${_purchaseDate.year}'), trailing: const Icon(Icons.calendar_today_outlined), onTap: () async { final d = await showDatePicker(context: context, initialDate: _purchaseDate, firstDate: DateTime(2000), lastDate: DateTime(2035)); if (d!=null) setState(()=>_purchaseDate=d);}),
      TextFormField(controller: _price, decoration: const InputDecoration(labelText: 'Purchase Price'), keyboardType: TextInputType.number, validator: AppValidators.amount),
      const SizedBox(height:12), DropdownButtonFormField<String>(initialValue: _currency, decoration: const InputDecoration(labelText: 'Currency'), items: const ['USD','JPY','EUR','PKR'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>setState(()=>_currency=v??'USD')),
      const SizedBox(height:12), TextFormField(controller: _auction, decoration: const InputDecoration(labelText: 'Auction Fees'), keyboardType: TextInputType.number),
      const SizedBox(height:12), TextFormField(controller: _japan, decoration: const InputDecoration(labelText: 'Japan Transportation'), keyboardType: TextInputType.number),
      const SizedBox(height:12), TextFormField(controller: _container, decoration: const InputDecoration(labelText: 'Container Number')),
      const SizedBox(height:12), DropdownButtonFormField<String>(initialValue: _status, decoration: const InputDecoration(labelText: 'Status'), items: const ['Purchased','At Warehouse','At Japan Port','In Transit','Arrived in Ireland','Customs Clearance','Delivered','Sold'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>setState(()=>_status=v??'Purchased')),
      const SizedBox(height:12), TextFormField(controller: _notes, decoration: const InputDecoration(labelText: 'Notes'), maxLines: 3),
      const SizedBox(height:24), MuallimGoldButton(label: 'Save Vehicle', onPressed: _save, isLoading: _loading),
    ]))));
  }
}

