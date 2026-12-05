import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key, this.initialType, this.transactionId});
  final String? initialType;
  final String? transactionId;
  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late TransactionType _type;
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _description = TextEditingController();
  String _currency = 'USD';
  String _category = 'Food';
  String _payment = 'Cash';
  DateTime _date = DateTime.now();
  bool _loading = false;
  String? _attachment;

  final _expenseCategories = const ['Food', 'Shopping', 'Transportation', 'Rent', 'Utilities', 'Travel', 'Healthcare', 'Education', 'Other'];
  final _incomeCategories = const ['Salary', 'Business Income', 'Investment', 'Gift', 'Rental Income', 'Other'];

  @override
  void initState() {
    super.initState();
    _type = widget.initialType == 'income' ? TransactionType.income : TransactionType.expense;
    _category = _type == TransactionType.income ? _incomeCategories.first : _expenseCategories.first;
    final id = widget.transactionId;
    if (id != null) {
      final tx = ref.read(appStateProvider).personalTransactions.where((e) => e.id == id).firstOrNull;
      if (tx != null) {
        _type = tx.type;
        _title.text = tx.title;
        _amount.text = tx.amount.toStringAsFixed(2);
        _currency = tx.currency;
        _category = tx.category;
        _payment = tx.paymentMethod;
        _date = tx.date;
        _description.text = tx.description;
        _attachment = tx.attachment;
      }
    }
  }

  @override
  void dispose() { _title.dispose(); _amount.dispose(); _description.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final tx = MoneyTransaction(
      id: widget.transactionId ?? const Uuid().v4(),
      title: _title.text.trim(),
      category: _category,
      amount: double.parse(_amount.text.trim()),
      currency: _currency,
      date: _date,
      paymentMethod: _payment,
      type: _type,
      description: _description.text.trim(),
      attachment: _attachment,
    );
    final notifier = ref.read(appStateProvider.notifier);
    if (widget.transactionId != null) {
      notifier.updatePersonalTransaction(tx);
    } else {
      notifier.addPersonalTransaction(tx);
    }
    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.transactionId != null ? 'Transaction updated' : 'Transaction added')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final categories = _type == TransactionType.income ? _incomeCategories : _expenseCategories;
    if (!categories.contains(_category)) _category = categories.first;
    return Scaffold(
      appBar: AppBar(title: Text(widget.transactionId != null ? 'Edit Transaction' : _type == TransactionType.income ? 'Add Income' : 'Add Expense')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Form(
          key: _formKey,
          child: Column(children: [
            DropdownButtonFormField<TransactionType>(initialValue: _type, decoration: const InputDecoration(labelText: 'Transaction Type'), items: TransactionType.values.map((e) => DropdownMenuItem(value: e, child: Text(e == TransactionType.income ? 'Income' : 'Expense'))).toList(), onChanged: (v) => setState(() { _type = v ?? TransactionType.expense; _category = (_type == TransactionType.income ? _incomeCategories : _expenseCategories).first; })),
            const SizedBox(height: 16),
            TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Title'), validator: (v) => AppValidators.required(v, 'Title')),
            const SizedBox(height: 16),
            TextFormField(controller: _amount, decoration: const InputDecoration(labelText: 'Amount'), keyboardType: TextInputType.number, validator: AppValidators.amount),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(initialValue: _currency, decoration: const InputDecoration(labelText: 'Currency'), items: const ['USD', 'EUR', 'PKR', 'JPY'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => _currency = v ?? 'USD')),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(initialValue: _category, decoration: const InputDecoration(labelText: 'Category'), items: categories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => _category = v ?? categories.first)),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date'),
              subtitle: Text('${_date.day}/${_date.month}/${_date.year}'),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () async {
                final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2035));
                if (picked != null) setState(() => _date = picked);
              },
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(initialValue: _payment, decoration: const InputDecoration(labelText: 'Payment Method'), items: const ['Cash', 'Bank Transfer', 'Credit/Debit Card', 'Other'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => _payment = v ?? 'Cash')),
            const SizedBox(height: 16),
            TextFormField(controller: _description, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3),
            const SizedBox(height: 16),
            OutlinedButton.icon(onPressed: () => setState(() => _attachment = 'receipt_${DateTime.now().millisecondsSinceEpoch}.jpg'), icon: const Icon(Icons.attach_file), label: Text(_attachment ?? 'Attach Receipt')),
            const SizedBox(height: 24),
            MuallimGoldButton(label: widget.transactionId != null ? 'Save Changes' : 'Save Transaction', onPressed: _save, isLoading: _loading),
          ]),
        ),
      ),
    );
  }
}
