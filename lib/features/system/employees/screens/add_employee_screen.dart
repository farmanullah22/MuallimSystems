import 'dart:convert';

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
  final _notes = TextEditingController();

  late final String _recordId;
  Employee? _existing;
  DateTime _joining = DateTime.now();
  String _payment = 'Bank Transfer';
  String _status = 'Active';
  String? _photoDocumentId;
  String? _imageUrl;
  bool _saving = false;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final requestedId = widget.employeeId;
    if (requestedId != null) {
      _existing = ref
          .read(appStateProvider)
          .employees
          .where((employee) => employee.id == requestedId)
          .firstOrNull;
      if (_existing == null) {
        _error = 'The selected employee record could not be found.';
      }
    }
    _recordId = _existing?.id ?? const Uuid().v4();

    final existing = _existing;
    if (existing != null) {
      _name.text = existing.name;
      _empId.text = existing.employeeId;
      _phone.text = existing.phone;
      _email.text = existing.email;
      _address.text = existing.address;
      _designation.text = existing.designation;
      _department.text = existing.department;
      _salary.text = _editableAmount(existing.baseSalary);
      _allowances.text = _editableAmount(existing.allowances);
      _deductions.text = _editableAmount(existing.deductions);
      _bank.text = existing.bankDetails;
      _notes.text = existing.notes;
      _joining = existing.joiningDate;
      _payment = existing.paymentMethod;
      _status = existing.status;
      _photoDocumentId = existing.photoDocumentId;
      _imageUrl = existing.imageUrl;
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _empId,
      _phone,
      _email,
      _address,
      _designation,
      _department,
      _salary,
      _allowances,
      _deductions,
      _bank,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  static String _editableAmount(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();

  static double _parseAmount(String value) =>
      double.tryParse(value.replaceAll(',', '').trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final document = ref
        .watch(appStateProvider)
        .documents
        .where((item) => item.id == _photoDocumentId)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.employeeId != null ? 'Edit Employee' : 'Add Employee'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.error, fontSize: 12.5),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              MuallimCard(
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: document == null
                          ? null
                          : () => DocumentService.preview(context, document),
                      child: _photoPreview(document),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Employee photo',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            document == null
                                ? 'Upload a profile photo. It is stored with the employee record and included in backups.'
                                : document.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _uploading || _saving ? null : _pickPhoto,
                                icon: _uploading
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.upload_file_outlined, size: 18),
                                label: Text(
                                  _photoDocumentId == null ? 'Upload photo' : 'Replace photo',
                                ),
                              ),
                              if (_photoDocumentId != null || _imageUrl != null)
                                TextButton(
                                  onPressed: _saving
                                      ? null
                                      : () => setState(() {
                                            _photoDocumentId = null;
                                            _imageUrl = null;
                                          }),
                                  child: const Text('Remove'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (value) => AppValidators.required(value, 'Name'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _empId,
                decoration: const InputDecoration(labelText: 'Employee ID'),
                validator: (value) => AppValidators.required(value, 'Employee ID'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _designation,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Designation'),
                validator: (value) => AppValidators.required(value, 'Designation'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _department,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Department'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: AppValidators.email,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone Number'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _address,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Joining Date'),
                subtitle: Text(AppFormatters.date(_joining)),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: _pickJoiningDate,
              ),
              const SizedBox(height: 4),
              TextFormField(
                controller: _salary,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Base Salary'),
                validator: AppValidators.amount,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _allowances,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Allowances'),
                      validator: (value) => _optionalAmount(value, 'Allowances'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _deductions,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Deductions'),
                      validator: (value) => _optionalAmount(value, 'Deductions'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _payment,
                decoration: const InputDecoration(labelText: 'Payment Method'),
                items: const ['Bank Transfer', 'Cash', 'Credit/Debit Card', 'Cheque', 'Other']
                    .map((method) =>
                        DropdownMenuItem(value: method, child: Text(method)))
                    .toList(),
                onChanged: (value) => setState(() => _payment = value ?? _payment),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bank,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Bank Details'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Employment Status'),
                items: const ['Active', 'On Leave', 'Inactive']
                    .map((status) =>
                        DropdownMenuItem(value: status, child: Text(status)))
                    .toList(),
                onChanged: (value) => setState(() => _status = value ?? _status),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notes,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Notes'),
              ),
              const SizedBox(height: 24),
              MuallimGoldButton(
                label: widget.employeeId != null ? 'Save Changes' : 'Add Employee',
                onPressed: _saving ? null : _save,
                isLoading: _saving,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photoPreview(AppDocument? document) {
    final bytes = document == null ? null : DocumentService.bytesOf(document);
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        color: AppColors.softGoldBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.25)),
      ),
      clipBehavior: Clip.antiAlias,
      child: bytes != null && document != null && document.isImage
          ? Image.memory(bytes, fit: BoxFit.cover)
          : _imageUrl != null
              ? Image.network(
                  _imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.person_outline, color: AppColors.primaryGold, size: 32),
                )
              : const Icon(Icons.person_outline, color: AppColors.primaryGold, size: 34),
    );
  }

  String? _optionalAmount(String? value, String label) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text.replaceAll(',', ''));
    if (parsed == null) return 'Enter a valid $label amount';
    if (parsed < 0) return '$label cannot be negative';
    return null;
  }

  Future<void> _pickJoiningDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _joining,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _joining = picked);
  }

  Future<void> _pickPhoto() async {
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        throw const AppDataException('The selected photo could not be read.');
      }
      if (bytes.length > 20 * 1024 * 1024) {
        throw const AppDataException('Files must be 20 MB or smaller.');
      }
      final extension = (file.extension ?? 'jpg').toLowerCase();
      final document = AppDocument(
        id: const Uuid().v4(),
        name: file.name,
        extension: extension,
        mimeType: _mimeType(extension),
        sizeBytes: bytes.length,
        category: 'Employee Documents',
        date: DateTime.now(),
        linkedEntityType: 'employee',
        linkedEntityId: _recordId,
        bytesBase64: base64Encode(bytes),
      );
      await ref.read(appStateProvider.notifier).addDocument(document);
      if (!mounted) return;
      setState(() {
        _photoDocumentId = document.id;
        _imageUrl = null;
      });
    } on AppDataException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not upload the photo: $error');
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
      final employee = Employee(
        id: _recordId,
        employeeId: _empId.text.trim(),
        name: _name.text.trim(),
        designation: _designation.text.trim(),
        department: _department.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
        joiningDate: _joining,
        baseSalary: _parseAmount(_salary.text),
        allowances: _parseAmount(_allowances.text),
        deductions: _parseAmount(_deductions.text),
        paymentMethod: _payment,
        status: _status,
        bankDetails: _bank.text.trim(),
        notes: _notes.text.trim(),
        imageUrl: _imageUrl,
        photoDocumentId: _photoDocumentId,
        createdAt: _existing?.createdAt,
        updatedAt: DateTime.now(),
      );
      final notifier = ref.read(appStateProvider.notifier);
      if (_existing != null) {
        await notifier.updateEmployee(employee);
      } else {
        await notifier.addEmployee(employee);
      }
      if (!mounted) return;
      context.pop();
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
          _error = 'Could not save the employee: $error';
        });
      }
    }
  }

  static String _mimeType(String extension) {
    return switch (extension) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'bmp' => 'image/bmp',
      _ => 'application/octet-stream',
    };
  }
}
