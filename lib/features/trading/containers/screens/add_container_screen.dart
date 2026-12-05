import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';

class AddContainerScreen extends ConsumerStatefulWidget {
  const AddContainerScreen({super.key, this.containerId});
  final String? containerId;
  @override
  ConsumerState<AddContainerScreen> createState() => _AddContainerScreenState();
}

class _AddContainerScreenState extends ConsumerState<AddContainerScreen> {
  final _form = GlobalKey<FormState>();
  final _number = TextEditingController(); final _company = TextEditingController(); final _depPort = TextEditingController(text: 'Yokohama, Japan'); final _destPort = TextEditingController(text: 'Dublin, Ireland'); final _cost = TextEditingController(); final _notes = TextEditingController();
  DateTime _dep = DateTime.now(); DateTime _eta = DateTime.now().add(const Duration(days: 35)); DateTime? _actual; String _status = 'At Japan Port'; String _currency = 'USD'; bool _loading = false;

  @override
  void initState() { super.initState(); final id = widget.containerId; if (id != null) { final c = ref.read(appStateProvider).containers.where((x)=>x.id==id).firstOrNull; if (c!=null) { _number.text=c.containerNumber; _company.text=c.shippingCompany; _depPort.text=c.departurePort; _destPort.text=c.destinationPort; _cost.text=c.containerCost.toStringAsFixed(0); _notes.text=c.notes; _dep=c.departureDate; _eta=c.estimatedArrival; _actual=c.actualArrival; _status=c.status; _currency=c.currency; }}}
  @override
  void dispose() { for (final c in [_number,_company,_depPort,_destPort,_cost,_notes]) { c.dispose(); } super.dispose(); }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(()=>_loading=true); await Future<void>.delayed(const Duration(milliseconds: 300));
    final c = ShippingContainer(id: widget.containerId ?? const Uuid().v4(), containerNumber: _number.text.trim(), shippingCompany: _company.text.trim(), departurePort: _depPort.text.trim(), destinationPort: _destPort.text.trim(), departureDate: _dep, estimatedArrival: _eta, actualArrival: _actual, containerCost: double.tryParse(_cost.text) ?? 0, currency: _currency, status: _status, vehicleIds: const [], notes: _notes.text.trim());
    final n = ref.read(appStateProvider.notifier); widget.containerId != null ? n.updateContainer(c) : n.addContainer(c);
    if (!mounted) return; context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text(widget.containerId != null ? 'Edit Container' : 'Add Container')), body: SingleChildScrollView(padding: const EdgeInsets.all(AppSpacing.screenPadding), child: Form(key: _form, child: Column(children: [
      TextFormField(controller: _number, decoration: const InputDecoration(labelText: 'Container Number'), validator: (v)=>AppValidators.required(v,'Container Number')),
      const SizedBox(height:12), TextFormField(controller: _company, decoration: const InputDecoration(labelText: 'Shipping Company')),
      const SizedBox(height:12), TextFormField(controller: _depPort, decoration: const InputDecoration(labelText: 'Departure Port')),
      const SizedBox(height:12), TextFormField(controller: _destPort, decoration: const InputDecoration(labelText: 'Destination Port')),
      const SizedBox(height:12), _date('Departure Date', _dep, (d)=>setState(()=>_dep=d)),
      _date('Estimated Arrival', _eta, (d)=>setState(()=>_eta=d)),
      _date('Actual Arrival', _actual ?? _eta, (d)=>setState(()=>_actual=d)),
      TextFormField(controller: _cost, decoration: const InputDecoration(labelText: 'Container Cost'), keyboardType: TextInputType.number, validator: AppValidators.amount),
      const SizedBox(height:12), DropdownButtonFormField<String>(initialValue: _currency, decoration: const InputDecoration(labelText: 'Currency'), items: const ['USD','EUR','PKR','JPY'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>setState(()=>_currency=v??'USD')),
      const SizedBox(height:12), DropdownButtonFormField<String>(initialValue: _status, decoration: const InputDecoration(labelText: 'Status'), items: const ['At Japan Port','In Transit','Ireland Port','Customs Clearance','Delivered'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>setState(()=>_status=v??_status)),
      const SizedBox(height:12), TextFormField(controller: _notes, decoration: const InputDecoration(labelText: 'Notes'), maxLines: 3),
      const SizedBox(height:24), MuallimGoldButton(label: 'Save Container', onPressed: _save, isLoading: _loading),
    ]))));
  }

  Widget _date(String label, DateTime value, ValueChanged<DateTime> onPick) => ListTile(contentPadding: EdgeInsets.zero, title: Text(label), subtitle: Text('${value.day}/${value.month}/${value.year}'), trailing: const Icon(Icons.calendar_today_outlined), onTap: () async { final d = await showDatePicker(context: context, initialDate: value, firstDate: DateTime(2000), lastDate: DateTime(2035)); if (d!=null) onPick(d); });
}

