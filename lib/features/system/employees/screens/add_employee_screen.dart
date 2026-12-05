import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';

class AddEmployeeScreen extends ConsumerStatefulWidget {
  const AddEmployeeScreen({super.key, this.employeeId});
  final String? employeeId;
  @override
  ConsumerState<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends ConsumerState<AddEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _empId = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _designation = TextEditingController();
  final _department = TextEditingController();
  final _salary = TextEditingController();
  final _allowances = TextEditingController(text: '0');
  final _deductions = TextEditingController(text: '0');
  final _bank = TextEditingController();
  DateTime _joining = DateTime.now();
  String _payment = 'Bank Transfer';
  String _status = 'Active';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final id = widget.employeeId;
    if (id != null) {
      final e = ref.read(appStateProvider).employees.where((x) => x.id == id).firstOrNull;
      if (e != null) {
        _name.text = e.name; _empId.text = e.employeeId; _phone.text = e.phone; _email.text = e.email; _address.text = e.address; _designation.text = e.designation; _department.text = e.department; _salary.text = e.baseSalary.toStringAsFixed(0); _allowances.text = e.allowances.toStringAsFixed(0); _deductions.text = e.deductions.toStringAsFixed(0); _bank.text = e.bankDetails; _joining = e.joiningDate; _payment = e.paymentMethod; _status = e.status;
      }
    }
  }

  @override
  void dispose() { for (final c in [_name,_empId,_phone,_email,_address,_designation,_department,_salary,_allowances,_deductions,_bank]) { c.dispose(); } super.dispose(); }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final emp = Employee(id: widget.employeeId ?? const Uuid().v4(), employeeId: _empId.text.trim(), name: _name.text.trim(), designation: _designation.text.trim(), department: _department.text.trim(), email: _email.text.trim(), phone: _phone.text.trim(), address: _address.text.trim(), joiningDate: _joining, baseSalary: double.tryParse(_salary.text) ?? 0, allowances: double.tryParse(_allowances.text) ?? 0, deductions: double.tryParse(_deductions.text) ?? 0, paymentMethod: _payment, status: _status, bankDetails: _bank.text.trim());
    final notifier = ref.read(appStateProvider.notifier);
    if (widget.employeeId != null) { notifier.updateEmployee(emp); } else { notifier.addEmployee(emp); }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.employeeId != null ? 'Employee updated' : 'Employee added')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.employeeId != null ? 'Edit Employee' : 'Add Employee')),
      body: SingleChildScrollView(padding: const EdgeInsets.all(AppSpacing.screenPadding), child: Form(key: _formKey, child: Column(children: [
        TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Full Name'), validator: (v)=>AppValidators.required(v,'Name')),
        const SizedBox(height: 12), TextFormField(controller: _empId, decoration: const InputDecoration(labelText: 'Employee ID'), validator: (v)=>AppValidators.required(v,'Employee ID')),
        const SizedBox(height: 12), TextFormField(controller: _phone, decoration: const InputDecoration(labelText: 'Phone Number')),
        const SizedBox(height: 12), TextFormField(controller: _email, decoration: const InputDecoration(labelText: 'Email'), validator: AppValidators.email),
        const SizedBox(height: 12), TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Address')),
        const SizedBox(height: 12), TextFormField(controller: _designation, decoration: const InputDecoration(labelText: 'Designation'), validator: (v)=>AppValidators.required(v,'Designation')),
        const SizedBox(height: 12), TextFormField(controller: _department, decoration: const InputDecoration(labelText: 'Department')),
        const SizedBox(height: 12), ListTile(contentPadding: EdgeInsets.zero, title: const Text('Joining Date'), subtitle: Text('${_joining.day}/${_joining.month}/${_joining.year}'), trailing: const Icon(Icons.calendar_today_outlined), onTap: () async { final d = await showDatePicker(context: context, initialDate: _joining, firstDate: DateTime(2000), lastDate: DateTime(2035)); if (d != null) setState(()=>_joining=d); }),
        const SizedBox(height: 12), TextFormField(controller: _salary, decoration: const InputDecoration(labelText: 'Base Salary'), keyboardType: TextInputType.number, validator: AppValidators.amount),
        const SizedBox(height: 12), TextFormField(controller: _allowances, decoration: const InputDecoration(labelText: 'Allowances'), keyboardType: TextInputType.number),
        const SizedBox(height: 12), TextFormField(controller: _deductions, decoration: const InputDecoration(labelText: 'Deductions'), keyboardType: TextInputType.number),
        const SizedBox(height: 12), DropdownButtonFormField<String>(initialValue: _payment, decoration: const InputDecoration(labelText: 'Payment Method'), items: const ['Bank Transfer','Cash','Credit/Debit Card','Other'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>setState(()=>_payment=v??'Bank Transfer')),
        const SizedBox(height: 12), TextFormField(controller: _bank, decoration: const InputDecoration(labelText: 'Bank Details')),
        const SizedBox(height: 12), DropdownButtonFormField<String>(initialValue: _status, decoration: const InputDecoration(labelText: 'Employment Status'), items: const ['Active','On Leave','Inactive'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>setState(()=>_status=v??'Active')),
        const SizedBox(height: 24), MuallimGoldButton(label: 'Save Employee', onPressed: _save, isLoading: _loading),
      ]))),
    );
  }
}
