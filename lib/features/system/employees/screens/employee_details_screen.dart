import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../data/services/document_service.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_states.dart';
import '../../../../shared/widgets/muallim_status_badge.dart';

class EmployeeDetailsScreen extends ConsumerStatefulWidget {
  const EmployeeDetailsScreen({super.key, required this.employeeId});

  final String employeeId;

  @override
  ConsumerState<EmployeeDetailsScreen> createState() =>
      _EmployeeDetailsScreenState();
}

class _EmployeeDetailsScreenState extends ConsumerState<EmployeeDetailsScreen> {
  bool _uploadingDocument = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final employee = state.employees
        .where((item) => item.id == widget.employeeId)
        .firstOrNull;

    if (employee == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const MuallimEmptyState(
          icon: Icons.person_off_outlined,
          title: 'Employee not found',
          message: 'The selected employee record is unavailable or was removed.',
        ),
      );
    }

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(employee.name),
          actions: [
            IconButton(
              tooltip: 'Edit employee',
              onPressed: () => context.push(
                '${AppRoutes.system}/employees/add?id=${employee.id}',
              ),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete employee',
              onPressed: () => _deleteEmployee(employee),
              icon: const Icon(Icons.delete_outline, color: AppColors.error),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Attendance'),
              Tab(text: 'Leave'),
              Tab(text: 'Documents'),
              Tab(text: 'Payroll History'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _overview(state, employee),
            _attendance(state, employee),
            _leave(state, employee),
            _documents(state, employee),
            _payroll(state, employee),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Overview
  // -------------------------------------------------------------------------

  Widget _overview(AppState state, Employee employee) {
    final base = state.settings.baseCurrency;
    final photo = state.documents
        .where((document) => document.id == employee.photoDocumentId)
        .firstOrNull;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        MuallimCard(
          child: Row(
            children: [
              GestureDetector(
                onTap: photo == null
                    ? null
                    : () => DocumentService.preview(context, photo),
                child: _avatar(employee, photo),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.name,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${employee.designation} • ${employee.department}',
                      style: const TextStyle(color: AppColors.mutedText),
                    ),
                    const SizedBox(height: 8),
                    MuallimStatusBadge(label: employee.status),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        MuallimCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Profile',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              _row('Employee ID', employee.employeeId),
              _row('Designation', employee.designation),
              _row('Department', employee.department),
              _row('Email', employee.email),
              _row('Phone', employee.phone),
              _row('Address', employee.address),
              _row('Joining Date', AppFormatters.date(employee.joiningDate)),
              _row('Payment Method', employee.paymentMethod),
              _row('Status', employee.status),
              _row('Bank Details', employee.bankDetails),
              _row('Notes', employee.notes),
            ],
          ),
        ),
        const SizedBox(height: 16),
        MuallimCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Compensation',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              _row('Base Salary', AppFormatters.currency(employee.baseSalary, currency: base)),
              _row('Allowances', AppFormatters.currency(employee.allowances, currency: base)),
              _row('Deductions', AppFormatters.currency(employee.deductions, currency: base)),
              const Divider(height: 22, color: AppColors.borderSoft),
              _row(
                'Net Salary',
                AppFormatters.currency(employee.netSalary, currency: base),
                highlight: true,
              ),
              const SizedBox(height: 4),
              Text(
                'Salaries are recorded in the base currency ($base).',
                style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _avatar(Employee employee, AppDocument? photo) {
    final bytes = photo == null ? null : DocumentService.bytesOf(photo);
    final image = bytes != null && photo != null && photo.isImage
        ? Image.memory(bytes, fit: BoxFit.cover)
        : employee.imageUrl != null && employee.imageUrl!.isNotEmpty
            ? Image.network(
                employee.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _avatarFallback(employee),
              )
            : _avatarFallback(employee);
    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: AppColors.softGoldBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.25)),
      ),
      clipBehavior: Clip.antiAlias,
      child: image,
    );
  }

  Widget _avatarFallback(Employee employee) {
    return Center(
      child: Text(
        _initials(employee.name),
        style: const TextStyle(
          color: AppColors.primaryGold,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Attendance
  // -------------------------------------------------------------------------

  Widget _attendance(AppState state, Employee employee) {
    final records = state.attendance
        .where((record) => record.employeeId == employee.id)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${records.length} attendance record(s)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openAttendanceDialog(employee),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
        ),
        Expanded(
          child: records.isEmpty
              ? const MuallimEmptyState(
                  icon: Icons.event_available_outlined,
                  title: 'No attendance yet',
                  message: 'Add attendance records to build this employee history.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    0,
                    AppSpacing.screenPadding,
                    24,
                  ),
                  itemCount: records.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    final record = records[index];
                    return MuallimCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppFormatters.date(record.date),
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _attendanceMeta(record),
                                  style: const TextStyle(
                                    color: AppColors.mutedText,
                                    fontSize: 12,
                                  ),
                                ),
                                if (record.notes.trim().isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    record.notes,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          MuallimStatusBadge(label: _attendanceLabel(record.status)),
                          IconButton(
                            tooltip: 'Edit attendance',
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                _openAttendanceDialog(employee, existing: record),
                            icon: const Icon(Icons.edit_outlined, size: 19),
                          ),
                          IconButton(
                            tooltip: 'Delete attendance',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _deleteAttendance(record),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.error,
                              size: 19,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _attendanceMeta(AttendanceRecord record) {
    final parts = <String>[];
    if (record.checkIn != null && record.checkIn!.trim().isNotEmpty) {
      parts.add('In ${record.checkIn}');
    }
    if (record.checkOut != null && record.checkOut!.trim().isNotEmpty) {
      parts.add('Out ${record.checkOut}');
    }
    if (parts.isEmpty) return 'No check-in / check-out time recorded';
    return parts.join(' • ');
  }

  static String _attendanceLabel(AttendanceStatus status) {
    return switch (status) {
      AttendanceStatus.present => 'Present',
      AttendanceStatus.absent => 'Absent',
      AttendanceStatus.late => 'Late',
      AttendanceStatus.halfDay => 'Half Day',
      AttendanceStatus.leave => 'Leave',
    };
  }

  Future<void> _openAttendanceDialog(
    Employee employee, {
    AttendanceRecord? existing,
  }) async {
    var date = existing?.date ?? DateTime.now();
    var status = existing?.status ?? AttendanceStatus.present;
    final checkIn = TextEditingController(text: existing?.checkIn ?? '');
    final checkOut = TextEditingController(text: existing?.checkOut ?? '');
    final notes = TextEditingController(text: existing?.notes ?? '');
    String? error;
    var saving = false;

    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setLocalState) {
          Future<void> save() async {
            setLocalState(() {
              saving = true;
              error = null;
            });
            try {
              final record = AttendanceRecord(
                id: existing?.id ?? const Uuid().v4(),
                employeeId: employee.id,
                date: date,
                status: status,
                checkIn: checkIn.text.trim().isEmpty ? null : checkIn.text.trim(),
                checkOut:
                    checkOut.text.trim().isEmpty ? null : checkOut.text.trim(),
                notes: notes.text.trim(),
                createdAt: existing?.createdAt,
              );
              await ref.read(appStateProvider.notifier).saveAttendance(record);
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop(true);
            } on AppDataException catch (exception) {
              if (dialogContext.mounted) {
                setLocalState(() {
                  saving = false;
                  error = exception.message;
                });
              }
            } catch (exception) {
              if (dialogContext.mounted) {
                setLocalState(() {
                  saving = false;
                  error = 'Could not save attendance: $exception';
                });
              }
            }
          }

          return AlertDialog(
            title: Text(existing == null ? 'Add attendance' : 'Edit attendance'),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (error != null) ...[
                      Text(
                        error!,
                        style: const TextStyle(color: AppColors.error, fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                    ],
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Date'),
                      subtitle: Text(AppFormatters.date(date)),
                      trailing: const Icon(Icons.calendar_today_outlined),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: date,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setLocalState(() => date = picked);
                      },
                    ),
                    DropdownButtonFormField<AttendanceStatus>(
                      initialValue: status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: AttendanceStatus.values
                          .map((value) => DropdownMenuItem(
                                value: value,
                                child: Text(_attendanceLabel(value)),
                              ))
                          .toList(),
                      onChanged: (value) =>
                          setLocalState(() => status = value ?? status),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: checkIn,
                            decoration: const InputDecoration(
                              labelText: 'Check-in',
                              hintText: '09:00',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: checkOut,
                            decoration: const InputDecoration(
                              labelText: 'Check-out',
                              hintText: '17:00',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notes,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Notes'),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving ? null : save,
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save'),
              ),
            ],
          );
        },
      ),
    );

    checkIn.dispose();
    checkOut.dispose();
    notes.dispose();
  }

  Future<void> _deleteAttendance(AttendanceRecord record) async {
    final confirmed = await _confirm(
      title: 'Delete attendance?',
      message: 'The ${AppFormatters.date(record.date)} attendance record will be removed.',
    );
    if (confirmed != true) return;
    try {
      await ref.read(appStateProvider.notifier).deleteAttendance(record.id);
    } on AppDataException catch (exception) {
      _showMessage(exception.message);
    } catch (exception) {
      _showMessage('Could not delete the attendance record: $exception');
    }
  }

  // -------------------------------------------------------------------------
  // Leave
  // -------------------------------------------------------------------------

  Widget _leave(AppState state, Employee employee) {
    final requests = state.leaveRequests
        .where((request) => request.employeeId == employee.id)
        .toList()
      ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${requests.length} leave request(s)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openLeaveDialog(employee),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Request leave'),
              ),
            ],
          ),
        ),
        Expanded(
          child: requests.isEmpty
              ? const MuallimEmptyState(
                  icon: Icons.beach_access_outlined,
                  title: 'No leave requests',
                  message: 'Add a leave request to track approval and duration.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    0,
                    AppSpacing.screenPadding,
                    24,
                  ),
                  itemCount: requests.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    final request = requests[index];
                    final pending = request.status == LeaveStatus.pending;
                    return MuallimCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  request.leaveType,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                              MuallimStatusBadge(label: _leaveLabel(request.status)),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${AppFormatters.date(request.startDate)} → ${AppFormatters.date(request.endDate)} • ${_daysLabel(request.days)}',
                            style: const TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 12,
                            ),
                          ),
                          if (request.reason.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              request.reason,
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          if (request.decidedAt != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Decided ${AppFormatters.date(request.decidedAt!)}${request.decidedBy == null ? '' : ' by ${request.decidedBy}'}',
                              style: const TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 11,
                              ),
                            ),
                          ],
                          if (pending) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _decideLeave(
                                    request,
                                    LeaveStatus.approved,
                                  ),
                                  icon: const Icon(Icons.check_rounded, size: 17),
                                  label: const Text('Approve'),
                                ),
                                TextButton.icon(
                                  onPressed: () => _decideLeave(
                                    request,
                                    LeaveStatus.rejected,
                                  ),
                                  icon: const Icon(Icons.close_rounded, size: 17),
                                  label: const Text('Reject'),
                                ),
                                TextButton.icon(
                                  onPressed: () => _deleteLeave(request),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.error,
                                    size: 17,
                                  ),
                                  label: const Text(
                                    'Delete',
                                    style: TextStyle(color: AppColors.error),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  static String _leaveLabel(LeaveStatus status) {
    return switch (status) {
      LeaveStatus.pending => 'Pending',
      LeaveStatus.approved => 'Approved',
      LeaveStatus.rejected => 'Rejected',
    };
  }

  static String _daysLabel(double days) {
    final rounded = days == days.roundToDouble() ? days.toStringAsFixed(0) : days.toString();
    return '$rounded day(s)';
  }

  Future<void> _openLeaveDialog(Employee employee) async {
    var start = DateTime.now();
    var end = DateTime.now();
    var type = 'Annual';
    final days = TextEditingController(text: '1');
    final reason = TextEditingController();
    String? error;
    var saving = false;

    void syncDays() {
      final computed = end.difference(start).inDays + 1;
      if (computed > 0) days.text = '$computed';
    }

    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setLocalState) {
          Future<void> save() async {
            if (end.isBefore(start)) {
              setLocalState(() => error = 'End date cannot be before the start date.');
              return;
            }
            final parsed = double.tryParse(days.text.replaceAll(',', '').trim());
            final computed = (end.difference(start).inDays + 1).toDouble();
            final resolvedDays = parsed ?? computed;
            if (resolvedDays <= 0) {
              setLocalState(() => error = 'Leave days must be greater than zero.');
              return;
            }
            setLocalState(() {
              saving = true;
              error = null;
            });
            try {
              final request = LeaveRequest(
                id: const Uuid().v4(),
                employeeId: employee.id,
                leaveType: type,
                startDate: start,
                endDate: end,
                days: resolvedDays,
                reason: reason.text.trim(),
              );
              await ref.read(appStateProvider.notifier).addLeaveRequest(request);
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop(true);
            } on AppDataException catch (exception) {
              if (dialogContext.mounted) {
                setLocalState(() {
                  saving = false;
                  error = exception.message;
                });
              }
            } catch (exception) {
              if (dialogContext.mounted) {
                setLocalState(() {
                  saving = false;
                  error = 'Could not save the leave request: $exception';
                });
              }
            }
          }

          return AlertDialog(
            title: const Text('Add leave request'),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (error != null) ...[
                      Text(
                        error!,
                        style: const TextStyle(color: AppColors.error, fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                    ],
                    DropdownButtonFormField<String>(
                      initialValue: type,
                      decoration: const InputDecoration(labelText: 'Leave type'),
                      items: const [
                        'Annual',
                        'Sick',
                        'Casual',
                        'Unpaid',
                        'Maternity',
                        'Other',
                      ]
                          .map((value) =>
                              DropdownMenuItem(value: value, child: Text(value)))
                          .toList(),
                      onChanged: (value) => setLocalState(() => type = value ?? type),
                    ),
                    const SizedBox(height: 6),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Start date'),
                      subtitle: Text(AppFormatters.date(start)),
                      trailing: const Icon(Icons.calendar_today_outlined),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: start,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked == null) return;
                        setLocalState(() {
                          start = picked;
                          if (end.isBefore(start)) end = start;
                          syncDays();
                        });
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('End date'),
                      subtitle: Text(AppFormatters.date(end)),
                      trailing: const Icon(Icons.calendar_today_outlined),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: end,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked == null) return;
                        setLocalState(() {
                          end = picked;
                          if (end.isBefore(start)) start = end;
                          syncDays();
                        });
                      },
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: days,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Days'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reason,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Reason'),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving ? null : save,
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Submit'),
              ),
            ],
          );
        },
      ),
    );

    days.dispose();
    reason.dispose();
  }

  Future<void> _decideLeave(LeaveRequest request, LeaveStatus status) async {
    try {
      await ref
          .read(appStateProvider.notifier)
          .decideLeaveRequest(request.id, status);
    } on AppDataException catch (exception) {
      _showMessage(exception.message);
    } catch (exception) {
      _showMessage('Could not update the leave request: $exception');
    }
  }

  Future<void> _deleteLeave(LeaveRequest request) async {
    if (request.status != LeaveStatus.pending) return;
    final confirmed = await _confirm(
      title: 'Delete leave request?',
      message:
          'The ${request.leaveType} request for ${AppFormatters.date(request.startDate)} will be removed.',
    );
    if (confirmed != true) return;
    try {
      await ref.read(appStateProvider.notifier).deleteLeaveRequest(request.id);
    } on AppDataException catch (exception) {
      _showMessage(exception.message);
    } catch (exception) {
      _showMessage('Could not delete the leave request: $exception');
    }
  }

  // -------------------------------------------------------------------------
  // Documents
  // -------------------------------------------------------------------------

  Widget _documents(AppState state, Employee employee) {
    final documents = state.documents
        .where((document) =>
            document.linkedEntityType == 'employee' &&
            document.linkedEntityId == employee.id)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${documents.length} document(s)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              TextButton.icon(
                onPressed: _uploadingDocument ? null : () => _uploadDocument(employee),
                icon: _uploadingDocument
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_outlined, size: 18),
                label: const Text('Upload'),
              ),
            ],
          ),
        ),
        Expanded(
          child: documents.isEmpty
              ? const MuallimEmptyState(
                  icon: Icons.folder_open_outlined,
                  title: 'No documents yet',
                  message:
                      'Upload contracts, ID copies or other files for this employee.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    0,
                    AppSpacing.screenPadding,
                    24,
                  ),
                  itemCount: documents.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    final document = documents[index];
                    return MuallimCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.softGoldBackground,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              document.isPdf
                                  ? Icons.picture_as_pdf_outlined
                                  : document.isImage
                                      ? Icons.image_outlined
                                      : Icons.insert_drive_file_outlined,
                              color: AppColors.primaryGold,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  document.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${document.category} • ${AppFormatters.date(document.date)} • ${document.size}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.mutedText,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Preview',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => DocumentService.preview(context, document),
                            icon: const Icon(Icons.visibility_outlined, size: 19),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _deleteDocument(document),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.error,
                              size: 19,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _uploadDocument(Employee employee) async {
    setState(() => _uploadingDocument = true);
    try {
      final result = await FilePicker.platform.pickFiles(withData: true);
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        throw const AppDataException('The selected file could not be read.');
      }
      if (bytes.length > 20 * 1024 * 1024) {
        throw const AppDataException('Files must be 20 MB or smaller.');
      }
      final extension = (file.extension ?? 'file').toLowerCase();
      final document = AppDocument(
        id: const Uuid().v4(),
        name: file.name,
        extension: extension,
        mimeType: _mimeType(extension),
        sizeBytes: bytes.length,
        category: 'Employee Documents',
        date: DateTime.now(),
        linkedEntityType: 'employee',
        linkedEntityId: employee.id,
        bytesBase64: base64Encode(bytes),
      );
      await ref.read(appStateProvider.notifier).addDocument(document);
      _showMessage('Uploaded ${file.name}.');
    } on AppDataException catch (exception) {
      _showMessage(exception.message);
    } catch (exception) {
      _showMessage('Could not upload the document: $exception');
    } finally {
      if (mounted) setState(() => _uploadingDocument = false);
    }
  }

  Future<void> _deleteDocument(AppDocument document) async {
    final confirmed = await _confirm(
      title: 'Delete document?',
      message: '"${document.name}" will be permanently removed.',
    );
    if (confirmed != true) return;
    try {
      await ref.read(appStateProvider.notifier).deleteDocument(document.id);
    } on AppDataException catch (exception) {
      _showMessage(exception.message);
    } catch (exception) {
      _showMessage('Could not delete the document: $exception');
    }
  }

  // -------------------------------------------------------------------------
  // Payroll history
  // -------------------------------------------------------------------------

  Widget _payroll(AppState state, Employee employee) {
    final records = state.payrollRecords
        .where((record) =>
            record.items.any((item) => item.employeeId == employee.id))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    if (records.isEmpty) {
      return const MuallimEmptyState(
        icon: Icons.payments_outlined,
        title: 'No payroll history',
        message: 'Approved payroll runs containing this employee will appear here.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      itemCount: records.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, index) {
        final record = records[index];
        final item = record.items.firstWhere(
          (entry) => entry.employeeId == employee.id,
        );
        return MuallimCard(
          onTap: () => context.push(
            '${AppRoutes.system}/payroll/${record.id}/slip/${employee.id}',
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.period,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      AppFormatters.date(record.date),
                      style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Net ${AppFormatters.currency(item.netSalary, currency: record.baseCurrency)}',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'Paid ${AppFormatters.currency(item.paidAmount, currency: record.baseCurrency)}',
                      style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  MuallimStatusBadge(label: record.status),
                  const SizedBox(height: 8),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // -------------------------------------------------------------------------
  // Shared helpers
  // -------------------------------------------------------------------------

  Future<void> _deleteEmployee(Employee employee) async {
    final confirmed = await _confirm(
      title: 'Delete employee?',
      message:
          '${employee.name} will be removed from the roster. Employees with attendance, leave, payroll or document history are protected and should be marked Inactive instead.',
    );
    if (confirmed != true) return;
    try {
      await ref.read(appStateProvider.notifier).deleteEmployee(employee.id);
      if (!mounted) return;
      context.pop();
    } on AppDataException catch (exception) {
      _showMessage(exception.message);
    } catch (exception) {
      _showMessage('Could not delete the employee: $exception');
    }
  }

  Future<bool?> _confirm({required String title, required String message}) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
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
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _row(String label, String value, {bool highlight = false}) {
    final text = value.trim().isEmpty ? '—' : value.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: highlight ? AppColors.primaryText : AppColors.mutedText,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
                color: highlight ? AppColors.primaryGold : AppColors.primaryText,
                fontSize: highlight ? 16 : 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'.toUpperCase();
  }

  static String _mimeType(String extension) {
    return switch (extension) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'txt' => 'text/plain',
      'csv' => 'text/csv',
      'xls' => 'application/vnd.ms-excel',
      'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'doc' => 'application/msword',
      'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      _ => 'application/octet-stream',
    };
  }
}
