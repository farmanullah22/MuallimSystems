import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../repositories/app_repository.dart';
import '../services/currency_service.dart';

/// Business rule violation that is safe to display to the user.
class AppDataException implements Exception {
  const AppDataException(this.message);
  final String message;
  @override
  String toString() => message;
}

final appRepositoryProvider = Provider<AppRepository>(
  (ref) => throw UnimplementedError('appRepositoryProvider must be overridden in main().'),
);

final initialAppStateProvider = Provider<AppState>((ref) => AppState.empty());

final appStateProvider = StateNotifierProvider<AppStateNotifier, AppState>((ref) {
  return AppStateNotifier(
    repository: ref.read(appRepositoryProvider),
    initialState: ref.read(initialAppStateProvider),
  );
});

class AppStateNotifier extends StateNotifier<AppState> {
  AppStateNotifier({
    required AppRepository repository,
    required AppState initialState,
  })  : _repository = repository,
        super(initialState);

  final AppRepository _repository;
  final Uuid _uuid = const Uuid();

  String get _actor {
    final settings = state.settings;
    if (settings.ownerEmail.isNotEmpty) return settings.ownerEmail;
    if (settings.ownerName.isNotEmpty) return settings.ownerName;
    return 'Owner';
  }

  // -------------------------------------------------------------------------
  // Commit / audit
  // -------------------------------------------------------------------------

  Future<void> _commit(
    AppState next, {
    required String action,
    required String entityType,
    required String entityId,
    required String description,
    bool audit = true,
  }) async {
    final previous = state;
    var committed = next;
    if (audit) {
      final log = AuditLog(
        id: _uuid.v4(),
        action: action,
        entityType: entityType,
        entityId: entityId,
        description: description,
        actor: _actor,
      );
      committed = next.copyWith(
        auditLogs: [log, ...next.auditLogs].take(2000).toList(growable: false),
      );
    }
    state = committed;
    try {
      await _repository.save(committed);
    } catch (_) {
      state = previous;
      throw const AppDataException(
        'Changes could not be saved to the local database. '
        'Your last action was rolled back. Please try again.',
      );
    }
  }

  AppNotification _notification({
    required String title,
    required String message,
    String type = 'general',
    String? entityType,
    String? entityId,
  }) {
    return AppNotification(
      id: _uuid.v4(),
      title: title,
      message: message,
      date: DateTime.now(),
      type: type,
      entityType: entityType,
      entityId: entityId,
    );
  }

  // -------------------------------------------------------------------------
  // Currency
  // -------------------------------------------------------------------------

  double? rateToBase(String currency, {DateTime? date}) {
    return CurrencyService.rateBetween(
      state.exchangeRates,
      currency,
      state.settings.baseCurrency,
      asOf: date ?? DateTime.now(),
    );
  }

  MoneyTransaction _normalizeTransaction(MoneyTransaction tx) {
    if (tx.title.trim().isEmpty) {
      throw const AppDataException('A transaction title is required.');
    }
    if (tx.amount <= 0) {
      throw const AppDataException('Amount must be greater than zero.');
    }
    if (tx.category.trim().isEmpty) {
      throw const AppDataException('Choose a category for this transaction.');
    }
    final base = state.settings.baseCurrency;
    if (tx.currency == base) {
      return tx.copyWith(exchangeRate: 1, baseCurrency: base, baseAmount: tx.amount);
    }
    final rate = rateToBase(tx.currency, date: tx.date);
    if (rate == null || rate <= 0) {
      throw AppDataException(
        'No exchange rate is configured for ${tx.currency} to $base. '
        'Add one in Settings → Exchange Rates before saving.',
      );
    }
    return tx.copyWith(
      exchangeRate: rate,
      baseCurrency: base,
      baseAmount: tx.amount * rate,
    );
  }

  Vehicle _normalizeVehicle(Vehicle vehicle) {
    if (vehicle.chassisNumber.trim().isEmpty) {
      throw const AppDataException('Chassis number is required.');
    }
    if (vehicle.purchasePrice < 0 ||
        vehicle.auctionFees < 0 ||
        vehicle.japanTransport < 0 ||
        vehicle.exportFees < 0 ||
        vehicle.shippingCost < 0 ||
        vehicle.customs < 0 ||
        vehicle.clearance < 0 ||
        vehicle.irelandTransport < 0 ||
        vehicle.otherCosts < 0) {
      throw const AppDataException('Vehicle costs cannot be negative.');
    }
    if (vehicle.sellingPrice != null && vehicle.sellingPrice! <= 0) {
      throw const AppDataException('Selling price must be greater than zero.');
    }
    final base = state.settings.baseCurrency;
    final rate = vehicle.currency == base
        ? 1.0
        : rateToBase(vehicle.currency, date: vehicle.purchaseDate);
    if (rate == null || rate <= 0) {
      throw AppDataException(
        'No exchange rate is configured for ${vehicle.currency} to $base. '
        'Add one in Settings → Exchange Rates before saving.',
      );
    }
    final json = vehicle.toJson()
      ..['exchangeRate'] = rate
      ..['baseCurrency'] = base
      ..['baseTotalCost'] = vehicle.totalCost * rate;
    return Vehicle.fromJson(json);
  }

  VehicleExpense _normalizeVehicleExpense(VehicleExpense expense) {
    final base = state.settings.baseCurrency;
    if (expense.currency == base) {
      return VehicleExpense.fromJson(
        expense.toJson()
          ..['exchangeRate'] = 1.0
          ..['baseCurrency'] = base
          ..['baseAmount'] = expense.amount,
      );
    }
    final rate = rateToBase(expense.currency, date: expense.date);
    if (rate == null || rate <= 0) {
      throw AppDataException(
        'No exchange rate is configured for ${expense.currency} to $base. '
        'Add one in Settings → Exchange Rates before saving.',
      );
    }
    return VehicleExpense.fromJson(
      expense.toJson()
        ..['exchangeRate'] = rate
        ..['baseCurrency'] = base
        ..['baseAmount'] = expense.amount * rate,
    );
  }

  ShippingContainer _normalizeContainer(ShippingContainer container) {
    if (container.containerNumber.trim().isEmpty) {
      throw const AppDataException('Container number is required.');
    }
    if (container.containerCost < 0) {
      throw const AppDataException('Container cost cannot be negative.');
    }
    final base = state.settings.baseCurrency;
    final rate = container.currency == base
        ? 1.0
        : rateToBase(container.currency, date: container.departureDate);
    if (rate == null || rate <= 0) {
      throw AppDataException(
        'No exchange rate is configured for ${container.currency} to $base. '
        'Add one in Settings → Exchange Rates before saving.',
      );
    }
    return ShippingContainer.fromJson(
      container.toJson()
        ..['exchangeRate'] = rate
        ..['baseCurrency'] = base,
    );
  }

  Future<void> addExchangeRate(ExchangeRate rate) async {
    if (rate.fromCurrency == rate.toCurrency) {
      throw const AppDataException('Choose two different currencies.');
    }
    if (rate.rate <= 0) {
      throw const AppDataException('The exchange rate must be greater than zero.');
    }
    final duplicate = state.exchangeRates.any(
      (r) =>
          r.fromCurrency == rate.fromCurrency &&
          r.toCurrency == rate.toCurrency &&
          _sameDay(r.effectiveDate, rate.effectiveDate),
    );
    if (duplicate) {
      throw const AppDataException(
        'A rate for this currency pair and date already exists. Delete it first or choose another date.',
      );
    }
    await _commit(
      state.copyWith(exchangeRates: [rate, ...state.exchangeRates]),
      action: 'create',
      entityType: 'exchangeRate',
      entityId: rate.id,
      description:
          'Set ${rate.fromCurrency} → ${rate.toCurrency} rate to ${rate.rate} effective ${_dateLabel(rate.effectiveDate)}',
    );
  }

  Future<void> deleteExchangeRate(String id) async {
    final existing = state.exchangeRates.where((r) => r.id == id).firstOrNull;
    if (existing == null) throw const AppDataException('Exchange rate not found.');
    await _commit(
      state.copyWith(exchangeRates: state.exchangeRates.where((r) => r.id != id).toList()),
      action: 'delete',
      entityType: 'exchangeRate',
      entityId: id,
      description:
          'Deleted ${existing.fromCurrency} → ${existing.toCurrency} rate from ${_dateLabel(existing.effectiveDate)}',
    );
  }

  // -------------------------------------------------------------------------
  // Personal finance
  // -------------------------------------------------------------------------

  Future<void> addPersonalTransaction(MoneyTransaction tx) async {
    final normalized = _normalizeTransaction(tx);
    await _commit(
      state.copyWith(personalTransactions: [normalized, ...state.personalTransactions]),
      action: 'create',
      entityType: 'personalTransaction',
      entityId: tx.id,
      description: 'Added ${tx.type.name} "${tx.title}" (${tx.currency} ${tx.amount})',
    );
  }

  Future<void> updatePersonalTransaction(MoneyTransaction tx) async {
    final normalized = _normalizeTransaction(tx);
    final exists = state.personalTransactions.any((e) => e.id == tx.id);
    if (!exists) throw const AppDataException('Transaction not found.');
    await _commit(
      state.copyWith(
        personalTransactions: state.personalTransactions
            .map((e) => e.id == tx.id ? normalized : e)
            .toList(),
      ),
      action: 'update',
      entityType: 'personalTransaction',
      entityId: tx.id,
      description: 'Updated transaction "${tx.title}"',
    );
  }

  Future<void> deletePersonalTransaction(String id) async {
    final tx = state.personalTransactions.where((e) => e.id == id).firstOrNull;
    if (tx == null) throw const AppDataException('Transaction not found.');
    final archived = tx.copyWith(deletedAt: DateTime.now());
    await _commit(
      state.copyWith(
        personalTransactions: state.personalTransactions.where((e) => e.id != id).toList(),
        archivedPersonalTransactions: [archived, ...state.archivedPersonalTransactions],
      ),
      action: 'delete',
      entityType: 'personalTransaction',
      entityId: id,
      description: 'Archived transaction "${tx.title}" (recoverable in the data file)',
    );
  }

  Future<void> addCompanyTransaction(MoneyTransaction tx) async {
    final normalized = _normalizeTransaction(tx);
    await _commit(
      state.copyWith(companyTransactions: [normalized, ...state.companyTransactions]),
      action: 'create',
      entityType: 'companyTransaction',
      entityId: tx.id,
      description: 'Added company ${tx.type.name} "${tx.title}" (${tx.currency} ${tx.amount})',
    );
  }

  Future<void> updateCompanyTransaction(MoneyTransaction tx) async {
    final normalized = _normalizeTransaction(tx);
    final exists = state.companyTransactions.any((e) => e.id == tx.id);
    if (!exists) throw const AppDataException('Company transaction not found.');
    await _commit(
      state.copyWith(
        companyTransactions:
            state.companyTransactions.map((e) => e.id == tx.id ? normalized : e).toList(),
      ),
      action: 'update',
      entityType: 'companyTransaction',
      entityId: tx.id,
      description: 'Updated company transaction "${tx.title}"',
    );
  }

  Future<void> deleteCompanyTransaction(String id) async {
    final tx = state.companyTransactions.where((e) => e.id == id).firstOrNull;
    if (tx == null) throw const AppDataException('Company transaction not found.');
    final archived = tx.copyWith(deletedAt: DateTime.now());
    await _commit(
      state.copyWith(
        companyTransactions: state.companyTransactions.where((e) => e.id != id).toList(),
        archivedCompanyTransactions: [archived, ...state.archivedCompanyTransactions],
      ),
      action: 'delete',
      entityType: 'companyTransaction',
      entityId: id,
      description: 'Archived company transaction "${tx.title}"',
    );
  }

  // -------------------------------------------------------------------------
  // Categories & budgets
  // -------------------------------------------------------------------------

  Future<void> addCategory(Category category) async {
    final name = category.name.trim();
    if (name.isEmpty) throw const AppDataException('Category name cannot be empty.');
    final duplicate = state.categories.any(
      (c) => c.name.toLowerCase() == name.toLowerCase() && c.type == category.type,
    );
    if (duplicate) {
      throw AppDataException('A ${category.type.name} category named "$name" already exists.');
    }
    final normalized = Category(
      id: category.id,
      name: name,
      type: category.type,
      createdAt: category.createdAt,
      updatedAt: DateTime.now(),
    );
    await _commit(
      state.copyWith(categories: [normalized, ...state.categories]),
      action: 'create',
      entityType: 'category',
      entityId: category.id,
      description: 'Created ${category.type.name} category "$name"',
    );
  }

  Future<void> updateCategory(Category category) async {
    final name = category.name.trim();
    if (name.isEmpty) throw const AppDataException('Category name cannot be empty.');
    final duplicate = state.categories.any(
      (c) =>
          c.id != category.id &&
          c.name.toLowerCase() == name.toLowerCase() &&
          c.type == category.type,
    );
    if (duplicate) {
      throw AppDataException('A ${category.type.name} category named "$name" already exists.');
    }
    final existing = state.categories.where((c) => c.id == category.id).firstOrNull;
    if (existing == null) throw const AppDataException('Category not found.');

    List<MoneyTransaction> rename(List<MoneyTransaction> items) => items
        .map(
          (t) => t.categoryId == category.id
              ? t.copyWith(category: name, updatedAt: DateTime.now())
              : t,
        )
        .toList();

    await _commit(
      state.copyWith(
        categories: state.categories
            .map((c) => c.id == category.id ? category.copyWith(name: name) : c)
            .toList(),
        personalTransactions: rename(state.personalTransactions),
        companyTransactions: rename(state.companyTransactions),
      ),
      action: 'update',
      entityType: 'category',
      entityId: category.id,
      description: 'Renamed category "${existing.name}" to "$name"',
    );
  }

  Future<void> deleteCategory(String id, {String? reassignToCategoryId}) async {
    final category = state.categories.where((c) => c.id == id).firstOrNull;
    if (category == null) throw const AppDataException('Category not found.');
    final usedBy = [...state.personalTransactions, ...state.companyTransactions]
        .where((t) => t.categoryId == id)
        .toList();
    if (usedBy.isNotEmpty && reassignToCategoryId == null) {
      throw AppDataException(
        'This category is used by ${usedBy.length} transaction(s). '
        'Reassign them to another category before deleting it.',
      );
    }
    Category? replacement;
    if (reassignToCategoryId != null) {
      replacement =
          state.categories.where((c) => c.id == reassignToCategoryId).firstOrNull;
      if (replacement == null) {
        throw const AppDataException('Replacement category not found.');
      }
    }

    List<MoneyTransaction> reassign(List<MoneyTransaction> items) => items
        .map(
          (t) => t.categoryId == id
              ? t.copyWith(
                  category: replacement?.name ?? t.category,
                  categoryId: replacement?.id ?? t.categoryId,
                  updatedAt: DateTime.now(),
                )
              : t,
        )
        .toList();

    await _commit(
      state.copyWith(
        categories: state.categories.where((c) => c.id != id).toList(),
        personalTransactions: reassign(state.personalTransactions),
        companyTransactions: reassign(state.companyTransactions),
      ),
      action: 'delete',
      entityType: 'category',
      entityId: id,
      description: replacement == null
          ? 'Deleted unused category "${category.name}"'
          : 'Deleted category "${category.name}" and reassigned transactions to "${replacement.name}"',
    );
  }

  Future<void> addBudget(Budget budget) async {
    if (budget.amount <= 0) {
      throw const AppDataException('Budget amount must be greater than zero.');
    }
    if (budget.endDate.isBefore(budget.startDate)) {
      throw const AppDataException('The budget end date cannot be before its start date.');
    }
    await _commit(
      state.copyWith(budgets: [budget, ...state.budgets]),
      action: 'create',
      entityType: 'budget',
      entityId: budget.id,
      description: 'Created budget "${budget.name}" for ${budget.category}',
    );
  }

  Future<void> updateBudget(Budget budget) async {
    if (budget.amount <= 0) {
      throw const AppDataException('Budget amount must be greater than zero.');
    }
    final exists = state.budgets.any((b) => b.id == budget.id);
    if (!exists) throw const AppDataException('Budget not found.');
    await _commit(
      state.copyWith(
        budgets: state.budgets.map((b) => b.id == budget.id ? budget : b).toList(),
      ),
      action: 'update',
      entityType: 'budget',
      entityId: budget.id,
      description: 'Updated budget "${budget.name}"',
    );
  }

  Future<void> deleteBudget(String id) async {
    final budget = state.budgets.where((b) => b.id == id).firstOrNull;
    if (budget == null) throw const AppDataException('Budget not found.');
    await _commit(
      state.copyWith(budgets: state.budgets.where((b) => b.id != id).toList()),
      action: 'delete',
      entityType: 'budget',
      entityId: id,
      description: 'Deleted budget "${budget.name}"',
    );
  }

  // -------------------------------------------------------------------------
  // Employees, attendance, leave
  // -------------------------------------------------------------------------

  Future<void> addEmployee(Employee employee) async {
    final code = employee.employeeId.trim();
    if (code.isEmpty || employee.name.trim().isEmpty) {
      throw const AppDataException('Employee ID and name are required.');
    }
    final duplicate = state.employees.any(
      (e) => e.employeeId.toLowerCase() == code.toLowerCase() && e.status != 'Deleted',
    );
    if (duplicate) {
      throw AppDataException('Employee ID "$code" is already in use.');
    }
    await _commit(
      state.copyWith(employees: [employee, ...state.employees]),
      action: 'create',
      entityType: 'employee',
      entityId: employee.id,
      description: 'Added employee ${employee.name} ($code)',
    );
  }

  Future<void> updateEmployee(Employee employee) async {
    final exists = state.employees.any((e) => e.id == employee.id);
    if (!exists) throw const AppDataException('Employee not found.');
    await _commit(
      state.copyWith(
        employees:
            state.employees.map((e) => e.id == employee.id ? employee : e).toList(),
      ),
      action: 'update',
      entityType: 'employee',
      entityId: employee.id,
      description: 'Updated employee ${employee.name} (${employee.employeeId})',
    );
  }

  Future<void> deleteEmployee(String id) async {
    final employee = state.employees.where((e) => e.id == id).firstOrNull;
    if (employee == null) throw const AppDataException('Employee not found.');
    final hasHistory = state.payrollRecords.any((r) => r.items.any((i) => i.employeeId == id)) ||
        state.attendance.any((a) => a.employeeId == id) ||
        state.leaveRequests.any((l) => l.employeeId == id) ||
        state.documents.any((d) => d.linkedEntityType == 'employee' && d.linkedEntityId == id);
    if (hasHistory) {
      throw AppDataException(
        '${employee.name} has attendance, leave, payroll or document history. '
        'Set their status to "Inactive" instead of deleting them so records stay intact.',
      );
    }
    await _commit(
      state.copyWith(employees: state.employees.where((e) => e.id != id).toList()),
      action: 'delete',
      entityType: 'employee',
      entityId: id,
      description: 'Deleted employee ${employee.name} (no financial history)',
    );
  }

  Future<void> saveAttendance(AttendanceRecord record) async {
    if (state.employees.every((e) => e.id != record.employeeId)) {
      throw const AppDataException('Employee not found.');
    }
    final existing = state.attendance
        .where(
          (a) => a.employeeId == record.employeeId && _sameDay(a.date, record.date),
        )
        .firstOrNull;
    final updated = existing == null
        ? [record, ...state.attendance]
        : state.attendance
            .map((a) => a.id == existing.id ? record : a)
            .toList(growable: false);
    await _commit(
      state.copyWith(attendance: updated),
      action: existing == null ? 'create' : 'update',
      entityType: 'attendance',
      entityId: record.id,
      description:
          'Marked ${record.status.name} for employee on ${_dateLabel(record.date)}',
    );
  }

  Future<void> deleteAttendance(String id) async {
    final record = state.attendance.where((a) => a.id == id).firstOrNull;
    if (record == null) throw const AppDataException('Attendance record not found.');
    await _commit(
      state.copyWith(attendance: state.attendance.where((a) => a.id != id).toList()),
      action: 'delete',
      entityType: 'attendance',
      entityId: id,
      description: 'Deleted attendance record for ${_dateLabel(record.date)}',
    );
  }

  Future<void> addLeaveRequest(LeaveRequest request) async {
    if (request.endDate.isBefore(request.startDate)) {
      throw const AppDataException('Leave end date cannot be before the start date.');
    }
    if (state.employees.every((e) => e.id != request.employeeId)) {
      throw const AppDataException('Employee not found.');
    }
    await _commit(
      state.copyWith(leaveRequests: [request, ...state.leaveRequests]),
      action: 'create',
      entityType: 'leave',
      entityId: request.id,
      description: 'Added leave request (${request.leaveType})',
    );
  }

  Future<void> decideLeaveRequest(String id, LeaveStatus status, {String? notes}) async {
    final request = state.leaveRequests.where((l) => l.id == id).firstOrNull;
    if (request == null) throw const AppDataException('Leave request not found.');
    final updated = request.copyWith(
      status: status,
      decidedBy: _actor,
      decidedAt: DateTime.now(),
      notes: notes ?? request.notes,
    );
    await _commit(
      state.copyWith(
        leaveRequests:
            state.leaveRequests.map((l) => l.id == id ? updated : l).toList(),
        notifications: status == LeaveStatus.approved
            ? [
                _notification(
                  title: 'Leave approved',
                  message: '${request.leaveType} leave was approved for ${_dateLabel(request.startDate)}.',
                  type: 'leave',
                  entityType: 'leave',
                  entityId: id,
                ),
                ...state.notifications,
              ]
            : state.notifications,
      ),
      action: status.name,
      entityType: 'leave',
      entityId: id,
      description: '${status.name == 'approved' ? 'Approved' : 'Rejected'} leave request',
    );
  }

  Future<void> deleteLeaveRequest(String id) async {
    final request = state.leaveRequests.where((l) => l.id == id).firstOrNull;
    if (request == null) throw const AppDataException('Leave request not found.');
    await _commit(
      state.copyWith(
        leaveRequests: state.leaveRequests.where((l) => l.id != id).toList(),
      ),
      action: 'delete',
      entityType: 'leave',
      entityId: id,
      description: 'Deleted leave request',
    );
  }

  // -------------------------------------------------------------------------
  // Payroll
  // -------------------------------------------------------------------------

  Future<void> savePayrollDraft(PayrollRecord record) async {
    if (record.items.isEmpty) {
      throw const AppDataException('A payroll draft must contain at least one employee.');
    }
    final seen = <String>{};
    for (final item in record.items) {
      if (!seen.add(item.employeeId)) {
        throw AppDataException('Duplicate payroll line for ${item.employeeName}.');
      }
      if (state.employees.every((e) => e.id != item.employeeId)) {
        throw AppDataException(
          '${item.employeeName} is not a registered employee. Match or remove the row first.',
        );
      }
    }
    final gross = record.items.fold<double>(
      0,
      (sum, i) => sum + i.baseSalary + i.allowances + i.bonuses + i.overtime,
    );
    final deductions = record.items.fold<double>(
      0,
      (sum, i) => sum + i.deductions + i.advances - i.otherAdjustments,
    );
    final net = record.items.fold<double>(0, (sum, i) => sum + i.netSalary);
    final draft = PayrollRecord(
      id: record.id,
      period: record.period,
      periodStart: record.periodStart,
      periodEnd: record.periodEnd,
      date: record.date,
      status: 'Draft',
      totalEmployees: record.items.length,
      grossSalary: gross,
      totalDeductions: deductions,
      totalBonuses: record.items.fold<double>(0, (s, i) => s + i.bonuses),
      totalOvertime: record.items.fold<double>(0, (s, i) => s + i.overtime),
      totalAdvances: record.items.fold<double>(0, (s, i) => s + i.advances),
      netPayroll: net,
      paidAmount: 0,
      sourceDocumentId: record.sourceDocumentId,
      baseCurrency: state.settings.baseCurrency,
      exchangeRate: 1,
      notes: record.notes,
      items: record.items,
      createdAt: record.createdAt,
      updatedAt: DateTime.now(),
    );
    final exists = state.payrollRecords.any((r) => r.id == draft.id);
    await _commit(
      state.copyWith(
        payrollRecords: exists
            ? state.payrollRecords.map((r) => r.id == draft.id ? draft : r).toList()
            : [draft, ...state.payrollRecords],
      ),
      action: exists ? 'update' : 'draft',
      entityType: 'payroll',
      entityId: draft.id,
      description: '${exists ? 'Updated' : 'Saved'} payroll draft for ${draft.period}',
    );
  }

  Future<void> deletePayrollDraft(String id) async {
    final record = state.payrollRecords.where((r) => r.id == id).firstOrNull;
    if (record == null) throw const AppDataException('Payroll draft not found.');
    if (record.status != 'Draft') {
      throw const AppDataException('Only draft payroll runs can be deleted.');
    }
    await _commit(
      state.copyWith(payrollRecords: state.payrollRecords.where((r) => r.id != id).toList()),
      action: 'delete',
      entityType: 'payroll',
      entityId: id,
      description: 'Deleted payroll draft for ${record.period}',
    );
  }

  Future<void> approvePayroll(PayrollRecord record, {String? sourceDocumentId}) async {
    if (record.items.isEmpty) {
      throw const AppDataException('A payroll run must contain at least one employee.');
    }
    final duplicateRun = state.payrollRecords.any(
      (r) =>
          r.status != 'Cancelled' &&
          r.status != 'Draft' &&
          r.periodStart.year == record.periodStart.year &&
          r.periodStart.month == record.periodStart.month &&
          r.periodEnd.year == record.periodEnd.year &&
          r.periodEnd.month == record.periodEnd.month,
    );
    if (duplicateRun) {
      throw const AppDataException(
        'An approved payroll run already exists for this period. '
        'Cancel it before creating another one.',
      );
    }
    final seen = <String>{};
    for (final item in record.items) {
      if (!seen.add(item.employeeId)) {
        throw AppDataException('Duplicate payroll line for ${item.employeeName}.');
      }
      if (state.employees.every((e) => e.id != item.employeeId)) {
        throw AppDataException(
          '${item.employeeName} is not a registered employee. Match or remove the row first.',
        );
      }
      if (item.baseSalary < 0 ||
          item.allowances < 0 ||
          item.bonuses < 0 ||
          item.overtime < 0 ||
          item.deductions < 0 ||
          item.advances < 0) {
        throw AppDataException('Negative salary values are not allowed for ${item.employeeName}.');
      }
    }

    final items = record.items
        .map(
          (i) => PayrollItem(
            id: i.id,
            employeeId: i.employeeId,
            employeeCode: i.employeeCode,
            employeeName: i.employeeName,
            baseSalary: i.baseSalary,
            allowances: i.allowances,
            bonuses: i.bonuses,
            overtime: i.overtime,
            deductions: i.deductions,
            advances: i.advances,
            otherAdjustments: i.otherAdjustments,
            paidAmount: i.paidAmount,
            notes: i.notes,
          ),
        )
        .toList();
    final gross = items.fold<double>(
      0,
      (sum, i) => sum + i.baseSalary + i.allowances + i.bonuses + i.overtime,
    );
    final deductions = items.fold<double>(
      0,
      (sum, i) => sum + i.deductions + i.advances - i.otherAdjustments,
    );
    final net = items.fold<double>(0, (sum, i) => sum + i.netSalary);
    final finalRecord = PayrollRecord(
      id: record.id,
      period: record.period,
      periodStart: record.periodStart,
      periodEnd: record.periodEnd,
      date: DateTime.now(),
      status: 'Approved',
      totalEmployees: items.length,
      grossSalary: gross,
      totalDeductions: deductions,
      totalBonuses: items.fold<double>(0, (s, i) => s + i.bonuses),
      totalOvertime: items.fold<double>(0, (s, i) => s + i.overtime),
      totalAdvances: items.fold<double>(0, (s, i) => s + i.advances),
      netPayroll: net,
      paidAmount: 0,
      approvedAt: DateTime.now(),
      approvedBy: _actor,
      sourceDocumentId: sourceDocumentId ?? record.sourceDocumentId,
      baseCurrency: state.settings.baseCurrency,
      exchangeRate: 1,
      notes: record.notes,
      items: items,
      createdAt: record.createdAt,
      updatedAt: DateTime.now(),
    );
    await _commit(
      state.copyWith(
        payrollRecords: [
          finalRecord,
          ...state.payrollRecords.where(
            (r) =>
                r.id != finalRecord.id &&
                !(r.status == 'Draft' &&
                    r.periodStart.year == finalRecord.periodStart.year &&
                    r.periodStart.month == finalRecord.periodStart.month),
          ),
        ],
        notifications: [
          _notification(
            title: 'Payroll approved',
            message:
                '${finalRecord.period}: ${items.length} employee(s), net payroll ${_money(net)}.',
            type: 'payroll',
            entityType: 'payroll',
            entityId: finalRecord.id,
          ),
          ...state.notifications,
        ],
      ),
      action: 'approve',
      entityType: 'payroll',
      entityId: finalRecord.id,
      description:
          'Approved ${finalRecord.period} payroll for ${items.length} employee(s), net ${_money(net)}',
    );
  }

  Future<void> markPayrollPaid(String id, double amount) async {
    final record = state.payrollRecords.where((r) => r.id == id).firstOrNull;
    if (record == null) throw const AppDataException('Payroll run not found.');
    if (record.status == 'Cancelled') {
      throw const AppDataException('A cancelled payroll run cannot be paid.');
    }
    if (amount <= 0) throw const AppDataException('Payment amount must be greater than zero.');
    if (amount > record.pendingAmount + 0.005) {
      throw AppDataException(
        'Payment exceeds the outstanding payroll balance of ${_money(record.pendingAmount)}.',
      );
    }
    final paid = (record.paidAmount + amount).clamp(0, record.netPayroll).toDouble();
    var remaining = amount;
    final updatedItems = <PayrollItem>[];
    for (final item in record.items) {
      var itemPaid = item.paidAmount;
      final outstanding = (item.netSalary - item.paidAmount).clamp(0, double.infinity).toDouble();
      if (remaining > 0 && outstanding > 0) {
        final applied = remaining < outstanding ? remaining : outstanding;
        itemPaid += applied;
        remaining -= applied;
      }
      updatedItems.add(
        PayrollItem(
          id: item.id,
          employeeId: item.employeeId,
          employeeCode: item.employeeCode,
          employeeName: item.employeeName,
          baseSalary: item.baseSalary,
          allowances: item.allowances,
          bonuses: item.bonuses,
          overtime: item.overtime,
          deductions: item.deductions,
          advances: item.advances,
          otherAdjustments: item.otherAdjustments,
          netSalary: item.netSalary,
          paidAmount: itemPaid,
          notes: item.notes,
        ),
      );
    }
    final updated = record.copyWith(
      paidAmount: paid,
      status: paid >= record.netPayroll ? 'Paid' : 'Partially Paid',
      updatedAt: DateTime.now(),
    );
    final withItems = PayrollRecord(
      id: updated.id,
      period: updated.period,
      periodStart: updated.periodStart,
      periodEnd: updated.periodEnd,
      date: updated.date,
      status: updated.status,
      totalEmployees: updated.totalEmployees,
      grossSalary: updated.grossSalary,
      totalDeductions: updated.totalDeductions,
      totalBonuses: updated.totalBonuses,
      totalOvertime: updated.totalOvertime,
      totalAdvances: updated.totalAdvances,
      netPayroll: updated.netPayroll,
      paidAmount: updated.paidAmount,
      approvedAt: updated.approvedAt,
      approvedBy: updated.approvedBy,
      sourceDocumentId: updated.sourceDocumentId,
      baseCurrency: updated.baseCurrency,
      exchangeRate: updated.exchangeRate,
      notes: updated.notes,
      items: updatedItems,
      createdAt: updated.createdAt,
      updatedAt: updated.updatedAt,
    );
    await _commit(
      state.copyWith(
        payrollRecords: state.payrollRecords
            .map((r) => r.id == id ? withItems : r)
            .toList(growable: false),
      ),
      action: 'payment',
      entityType: 'payroll',
      entityId: id,
      description: 'Recorded payroll payment of ${_money(amount)} for ${record.period}',
    );
  }

  Future<void> cancelPayroll(String id, {String reason = ''}) async {
    final record = state.payrollRecords.where((r) => r.id == id).firstOrNull;
    if (record == null) throw const AppDataException('Payroll run not found.');
    if (record.paidAmount > 0) {
      throw const AppDataException(
        'This payroll has payments recorded and cannot be cancelled.',
      );
    }
    final updated = record.copyWith(
      status: 'Cancelled',
      notes: reason.isEmpty ? record.notes : '${record.notes}\nCancelled: $reason',
      updatedAt: DateTime.now(),
    );
    await _commit(
      state.copyWith(
        payrollRecords:
            state.payrollRecords.map((r) => r.id == id ? updated : r).toList(),
      ),
      action: 'cancel',
      entityType: 'payroll',
      entityId: id,
      description: 'Cancelled payroll ${record.period}',
    );
  }

  // -------------------------------------------------------------------------
  // Vehicles, expenses, containers
  // -------------------------------------------------------------------------

  Future<void> addVehicle(Vehicle vehicle) async {
    final normalized = _normalizeVehicle(vehicle);
    final duplicate = state.vehicles.any(
      (v) =>
          v.chassisNumber.trim().isNotEmpty &&
          v.chassisNumber.toLowerCase() == normalized.chassisNumber.toLowerCase(),
    );
    if (duplicate) {
      throw AppDataException('A vehicle with chassis ${normalized.chassisNumber} already exists.');
    }
    await _commit(
      state.copyWith(vehicles: [normalized, ...state.vehicles]),
      action: 'create',
      entityType: 'vehicle',
      entityId: vehicle.id,
      description: 'Added vehicle ${normalized.title} (${normalized.chassisNumber})',
    );
  }

  Future<void> updateVehicle(Vehicle vehicle) async {
    final normalized = _normalizeVehicle(vehicle);
    final exists = state.vehicles.any((v) => v.id == vehicle.id);
    if (!exists) throw const AppDataException('Vehicle not found.');
    final duplicate = state.vehicles.any(
      (v) =>
          v.id != vehicle.id &&
          v.chassisNumber.trim().isNotEmpty &&
          v.chassisNumber.toLowerCase() == normalized.chassisNumber.toLowerCase(),
    );
    if (duplicate) {
      throw AppDataException('A vehicle with chassis ${normalized.chassisNumber} already exists.');
    }
    await _commit(
      state.copyWith(
        vehicles: state.vehicles.map((v) => v.id == vehicle.id ? normalized : v).toList(),
      ),
      action: normalized.sellingPrice != null ? 'sale' : 'update',
      entityType: 'vehicle',
      entityId: vehicle.id,
      description: normalized.sellingPrice != null
          ? 'Recorded sale of ${normalized.title} for ${normalized.currency} ${normalized.sellingPrice}'
          : 'Updated vehicle ${normalized.title}',
    );
  }

  Future<void> recordVehicleSale({
    required String vehicleId,
    required double sellingPrice,
    required DateTime sellingDate,
    required String buyerName,
    String buyerContact = '',
    String paymentStatus = 'Paid',
    String paymentMethod = 'Bank Transfer',
    String notes = '',
  }) async {
    if (sellingPrice <= 0) {
      throw const AppDataException('Selling price must be greater than zero.');
    }
    final vehicle = state.vehicles.where((v) => v.id == vehicleId).firstOrNull;
    if (vehicle == null) throw const AppDataException('Vehicle not found.');
    final json = vehicle.toJson()
      ..['sellingPrice'] = sellingPrice
      ..['sellingDate'] = sellingDate.toIso8601String()
      ..['buyerName'] = buyerName.trim()
      ..['buyerContact'] = buyerContact
      ..['paymentStatus'] = paymentStatus
      ..['salePaymentMethod'] = paymentMethod
      ..['saleNotes'] = notes
      ..['status'] = 'Sold'
      ..['updatedAt'] = DateTime.now().toIso8601String();
    final updated = Vehicle.fromJson(json);
    await _commit(
      state.copyWith(
        vehicles: state.vehicles.map((v) => v.id == vehicleId ? updated : v).toList(),
      ),
      action: 'sale',
      entityType: 'vehicle',
      entityId: vehicleId,
      description:
          'Sold ${vehicle.title} for ${vehicle.currency} $sellingPrice (cost ${vehicle.currency} ${vehicle.totalCost})',
    );
  }

  Future<void> deleteVehicle(String id) async {
    final vehicle = state.vehicles.where((v) => v.id == id).firstOrNull;
    if (vehicle == null) throw const AppDataException('Vehicle not found.');
    final linked = state.containers.any((c) => c.vehicleIds.contains(id));
    if (linked) {
      throw const AppDataException(
        'This vehicle is assigned to a container. Remove it from the container first.',
      );
    }
    final expenses = state.vehicleExpenses.where((e) => e.vehicleId == id).toList();
    if (expenses.isNotEmpty) {
      throw AppDataException(
        'This vehicle has ${expenses.length} expense record(s). '
        'Delete those expenses first or keep the vehicle for financial history.',
      );
    }
    await _commit(
      state.copyWith(vehicles: state.vehicles.where((v) => v.id != id).toList()),
      action: 'delete',
      entityType: 'vehicle',
      entityId: id,
      description: 'Deleted vehicle ${vehicle.title}',
    );
  }

  Future<void> addVehicleExpense(VehicleExpense expense) async {
    if (state.vehicles.every((v) => v.id != expense.vehicleId)) {
      throw const AppDataException('Vehicle not found.');
    }
    final normalized = _normalizeVehicleExpense(expense);
    await _commit(
      state.copyWith(vehicleExpenses: [normalized, ...state.vehicleExpenses]),
      action: 'create',
      entityType: 'vehicleExpense',
      entityId: expense.id,
      description: 'Added ${expense.category} expense for vehicle (${expense.currency} ${expense.amount})',
    );
  }

  Future<void> updateVehicleExpense(VehicleExpense expense) async {
    final exists = state.vehicleExpenses.any((e) => e.id == expense.id);
    if (!exists) throw const AppDataException('Expense not found.');
    final normalized = _normalizeVehicleExpense(expense);
    await _commit(
      state.copyWith(
        vehicleExpenses: state.vehicleExpenses
            .map((e) => e.id == expense.id ? normalized : e)
            .toList(),
      ),
      action: 'update',
      entityType: 'vehicleExpense',
      entityId: expense.id,
      description: 'Updated vehicle expense "${expense.description}"',
    );
  }

  Future<void> deleteVehicleExpense(String id) async {
    final expense = state.vehicleExpenses.where((e) => e.id == id).firstOrNull;
    if (expense == null) throw const AppDataException('Expense not found.');
    final archived = VehicleExpense.fromJson(
      expense.toJson()..['deletedAt'] = DateTime.now().toIso8601String(),
    );
    await _commit(
      state.copyWith(
        vehicleExpenses: state.vehicleExpenses.where((e) => e.id != id).toList(),
        archivedVehicleExpenses: [archived, ...state.archivedVehicleExpenses],
      ),
      action: 'delete',
      entityType: 'vehicleExpense',
      entityId: id,
      description: 'Archived vehicle expense "${expense.description}"',
    );
  }

  void _validateContainerAssignments(
    ShippingContainer container, {
    required String? currentContainerId,
  }) {
    final unique = <String>{};
    for (final id in container.vehicleIds) {
      if (!unique.add(id)) {
        throw const AppDataException('A vehicle cannot be assigned twice.');
      }
      final vehicle = state.vehicles.where((v) => v.id == id).firstOrNull;
      if (vehicle == null) {
        throw const AppDataException('One of the selected vehicles no longer exists.');
      }
      final owner = state.containers
          .where((c) => c.id != currentContainerId && c.vehicleIds.contains(id))
          .firstOrNull;
      if (owner != null) {
        throw AppDataException(
          '${vehicle.title} is already assigned to container ${owner.containerNumber}. '
          'Remove it from that container first.',
        );
      }
    }
  }

  List<Vehicle> _syncContainerVehicles({
    required ShippingContainer container,
    required Set<String> previousVehicleIds,
    required String? previousContainerNumber,
  }) {
    return state.vehicles.map((vehicle) {
      final wasAssigned = previousVehicleIds.contains(vehicle.id);
      final isAssigned = container.vehicleIds.contains(vehicle.id);
      if (!wasAssigned && !isAssigned) return vehicle;
      final json = vehicle.toJson();
      if (isAssigned) {
        json['containerNumber'] = container.containerNumber;
        json['status'] = vehicle.status == 'Purchased'
            ? 'Assigned to Container'
            : vehicle.status;
      } else if (previousContainerNumber != null &&
          vehicle.containerNumber == previousContainerNumber) {
        json['containerNumber'] = '';
        json['status'] = vehicle.status == 'Assigned to Container'
            ? 'Purchased'
            : vehicle.status;
      }
      return Vehicle.fromJson(json);
    }).toList(growable: false);
  }

  Future<void> addContainer(ShippingContainer container) async {
    final duplicate = state.containers.any(
      (c) =>
          c.id != container.id &&
          c.containerNumber.toLowerCase() == container.containerNumber.toLowerCase(),
    );
    if (duplicate) {
      throw AppDataException('Container ${container.containerNumber} already exists.');
    }
    _validateContainerAssignments(container, currentContainerId: null);
    final normalized = _normalizeContainer(container);
    await _commit(
      state.copyWith(
        containers: [normalized, ...state.containers],
        vehicles: _syncContainerVehicles(
          container: normalized,
          previousVehicleIds: const {},
          previousContainerNumber: null,
        ),
      ),
      action: 'create',
      entityType: 'container',
      entityId: container.id,
      description: 'Created container ${container.containerNumber}',
    );
  }

  Future<void> updateContainer(ShippingContainer container) async {
    final existing = state.containers.where((c) => c.id == container.id).firstOrNull;
    if (existing == null) throw const AppDataException('Container not found.');
    final duplicate = state.containers.any(
      (c) =>
          c.id != container.id &&
          c.containerNumber.toLowerCase() == container.containerNumber.toLowerCase(),
    );
    if (duplicate) {
      throw AppDataException('Container ${container.containerNumber} already exists.');
    }
    _validateContainerAssignments(container, currentContainerId: container.id);
    final normalized = _normalizeContainer(container);
    await _commit(
      state.copyWith(
        containers:
            state.containers.map((c) => c.id == container.id ? normalized : c).toList(),
        vehicles: _syncContainerVehicles(
          container: normalized,
          previousVehicleIds: existing.vehicleIds.toSet(),
          previousContainerNumber: existing.containerNumber,
        ),
      ),
      action: 'update',
      entityType: 'container',
      entityId: container.id,
      description: 'Updated container ${container.containerNumber}',
    );
  }

  Future<void> assignVehiclesToContainer(String containerId, List<String> vehicleIds) async {
    final container = state.containers.where((c) => c.id == containerId).firstOrNull;
    if (container == null) throw const AppDataException('Container not found.');
    final unique = <String>{};
    for (final id in vehicleIds) {
      if (state.vehicles.every((v) => v.id != id)) {
        throw const AppDataException('One of the selected vehicles no longer exists.');
      }
      if (!unique.add(id)) {
        throw const AppDataException('A vehicle cannot be assigned twice.');
      }
    }
    final json = container.toJson()..['vehicleIds'] = unique.toList();
    final updated = ShippingContainer.fromJson(json);
    await updateContainer(updated);
  }

  Future<void> removeVehicleFromContainer(String containerId, String vehicleId) async {
    final container = state.containers.where((c) => c.id == containerId).firstOrNull;
    if (container == null) throw const AppDataException('Container not found.');
    await assignVehiclesToContainer(
      containerId,
      container.vehicleIds.where((id) => id != vehicleId).toList(),
    );
  }

  Future<void> deleteContainer(String id) async {
    final container = state.containers.where((c) => c.id == id).firstOrNull;
    if (container == null) throw const AppDataException('Container not found.');
    if (container.vehicleIds.isNotEmpty) {
      throw AppDataException(
        'This container still has ${container.vehicleIds.length} vehicle(s) assigned. '
        'Remove them first.',
      );
    }
    await _commit(
      state.copyWith(containers: state.containers.where((c) => c.id != id).toList()),
      action: 'delete',
      entityType: 'container',
      entityId: id,
      description: 'Deleted container ${container.containerNumber}',
    );
  }

  // -------------------------------------------------------------------------
  // Documents, notifications
  // -------------------------------------------------------------------------

  Future<void> addDocument(AppDocument document) async {
    const maxBytes = 20 * 1024 * 1024;
    if (document.sizeBytes > maxBytes) {
      throw const AppDataException('Files must be 20 MB or smaller.');
    }
    await _commit(
      state.copyWith(documents: [document, ...state.documents]),
      action: 'create',
      entityType: 'document',
      entityId: document.id,
      description: 'Uploaded document "${document.name}"',
    );
  }

  Future<void> deleteDocument(String id) async {
    final document = state.documents.where((d) => d.id == id).firstOrNull;
    if (document == null) throw const AppDataException('Document not found.');
    await _commit(
      state.copyWith(documents: state.documents.where((d) => d.id != id).toList()),
      action: 'delete',
      entityType: 'document',
      entityId: id,
      description: 'Deleted document "${document.name}"',
    );
  }

  // -------------------------------------------------------------------------
  // Personal statements & scanned files
  // -------------------------------------------------------------------------

  List<MoneyTransaction> _transactionsFromStatement(PersonalStatementRecord record) {
    final base = state.settings.baseCurrency;
    final created = <MoneyTransaction>[];
    for (final item in record.items) {
      if (item.amount <= 0) continue;
      final rate = item.currency == base
          ? 1.0
          : rateToBase(item.currency, date: item.date);
      final effectiveCurrency = item.currency.isNotEmpty ? item.currency : base;
      final effectiveRate = rate != null && rate > 0 ? rate : 1.0;
      created.add(
        MoneyTransaction(
          id: _uuid.v4(),
          title: item.title,
          category: item.category.isEmpty ? 'Other' : item.category,
          amount: item.amount,
          currency: effectiveCurrency,
          date: item.date,
          paymentMethod: item.paymentMethod.isEmpty ? 'Bank' : item.paymentMethod,
          type: item.type,
          description: [
            if (item.taxAmount > 0)
              'Tax: ${item.taxAmount.toStringAsFixed(2)} $effectiveCurrency',
            'Source: ${record.fileName} (${item.tableName}, row ${item.rowNumber})',
            if (item.notes.isNotEmpty) item.notes,
          ].join(' · '),
          attachment: record.fileName,
          attachmentDocumentId: record.documentId,
          exchangeRate: effectiveRate,
          baseCurrency: base,
          baseAmount: item.amount * effectiveRate,
        ),
      );
    }
    return created;
  }

  Future<void> addPersonalStatement(
    PersonalStatementRecord record,
    AppDocument document, {
    bool importToLedger = true,
  }) async {
    const maxBytes = 20 * 1024 * 1024;
    if (document.sizeBytes > maxBytes) {
      throw const AppDataException('Files must be 20 MB or smaller.');
    }

    final imported = importToLedger
        ? _transactionsFromStatement(record)
        : const <MoneyTransaction>[];
    final storedRecord = record.copyWith(
      importedToLedger: importToLedger && imported.isNotEmpty,
    );

    await _commit(
      state.copyWith(
        documents: [document, ...state.documents],
        personalStatements: [storedRecord, ...state.personalStatements],
        personalTransactions: [...imported, ...state.personalTransactions],
      ),
      action: 'create',
      entityType: 'personalStatement',
      entityId: storedRecord.id,
      description:
          'Uploaded "${storedRecord.fileName}" (${storedRecord.tables.length} tables, ${storedRecord.items.length} entries)',
    );
  }

  Future<int> importStatementToLedger(String statementId) async {
    final record =
        state.personalStatements.where((s) => s.id == statementId).firstOrNull;
    if (record == null) {
      throw const AppDataException('Uploaded statement record not found.');
    }
    if (record.importedToLedger) {
      throw const AppDataException('This file has already been imported into Personal Transactions.');
    }
    final imported = _transactionsFromStatement(record);
    if (imported.isEmpty) {
      throw const AppDataException('No scannable transactions were found in this file.');
    }

    await _commit(
      state.copyWith(
        personalTransactions: [...imported, ...state.personalTransactions],
        personalStatements: state.personalStatements
            .map((s) => s.id == statementId ? s.copyWith(importedToLedger: true) : s)
            .toList(),
      ),
      action: 'import',
      entityType: 'personalStatement',
      entityId: statementId,
      description: 'Imported ${imported.length} transactions from "${record.fileName}"',
    );
    return imported.length;
  }

  Future<void> deletePersonalStatement(
    String statementId, {
    bool removeImportedTransactions = false,
  }) async {
    final record =
        state.personalStatements.where((s) => s.id == statementId).firstOrNull;
    if (record == null) {
      throw const AppDataException('Uploaded statement record not found.');
    }
    final nextStatements =
        state.personalStatements.where((s) => s.id != statementId).toList();
    final nextDocs =
        state.documents.where((d) => d.id != record.documentId).toList();
    final nextTransactions = removeImportedTransactions
        ? state.personalTransactions
            .where((t) => t.attachmentDocumentId != record.documentId)
            .toList()
        : state.personalTransactions;

    await _commit(
      state.copyWith(
        personalStatements: nextStatements,
        documents: nextDocs,
        personalTransactions: nextTransactions,
      ),
      action: 'delete',
      entityType: 'personalStatement',
      entityId: statementId,
      description: 'Removed uploaded statement "${record.fileName}"',
    );
  }

  /// Flips all scanned items in a statement between Income and Expense and
  /// updates any linked personal transactions in the ledger.
  Future<void> toggleStatementDirection(String statementId) async {
    final record =
        state.personalStatements.where((s) => s.id == statementId).firstOrNull;
    if (record == null || record.items.isEmpty) return;

    final targetType = record.totalIncome >= record.totalExpense
        ? TransactionType.expense
        : TransactionType.income;

    final updatedItems = record.items
        .map(
          (item) => ScannedTransactionItem(
            id: item.id,
            title: item.title,
            category: targetType == TransactionType.income && item.category == 'Other'
                ? 'Income'
                : item.category,
            amount: item.amount,
            taxAmount: item.taxAmount,
            isTax: item.isTax,
            type: targetType,
            date: item.date,
            paymentMethod: item.paymentMethod,
            currency: item.currency,
            notes: item.notes,
            tableName: item.tableName,
            rowNumber: item.rowNumber,
          ),
        )
        .toList(growable: false);

    final nextIncome = targetType == TransactionType.income
        ? updatedItems.fold<double>(0, (s, i) => s + i.amount)
        : 0.0;
    final nextExpense = targetType == TransactionType.expense
        ? updatedItems.fold<double>(0, (s, i) => s + i.amount)
        : 0.0;

    final updatedRecord = record.copyWith(
      items: updatedItems,
      totalIncome: nextIncome,
      totalExpense: nextExpense,
    );

    final updatedTxs = state.personalTransactions.map((tx) {
      if (tx.attachmentDocumentId != record.documentId) return tx;
      return tx.copyWith(type: targetType);
    }).toList(growable: false);

    await _commit(
      state.copyWith(
        personalStatements: state.personalStatements
            .map((s) => s.id == statementId ? updatedRecord : s)
            .toList(),
        personalTransactions: updatedTxs,
      ),
      action: 'update',
      entityType: 'personalStatement',
      entityId: statementId,
      description: 'Marked "${record.fileName}" entries as ${targetType.name}',
    );
  }

  /// Clears all Personal Dashboard transactions, scanned statements, and
  /// uploaded personal documents while keeping Company & Trading data intact.
  Future<void> clearPersonalData() async {
    final personalDocIds = state.personalStatements
        .map((s) => s.documentId)
        .toSet();
    final remainingDocs = state.documents
        .where(
          (d) =>
              d.category != 'Personal Documents' &&
              d.linkedEntityType != 'personalStatement' &&
              !personalDocIds.contains(d.id),
        )
        .toList();

    await _commit(
      state.copyWith(
        personalTransactions: const [],
        archivedPersonalTransactions: const [],
        personalStatements: const [],
        documents: remainingDocs,
      ),
      action: 'clear',
      entityType: 'personalWorkspace',
      entityId: 'personal',
      description: 'Cleared all Personal Dashboard transactions and uploaded files',
    );
  }

  Future<void> markAllNotificationsRead() async {
    if (state.notifications.every((n) => n.read)) return;
    await _commit(
      state.copyWith(
        notifications: state.notifications.map((n) => n.copyWith(read: true)).toList(),
      ),
      action: 'update',
      entityType: 'notification',
      entityId: 'all',
      description: 'Marked all notifications read',
      audit: false,
    );
  }

  Future<void> clearNotifications() async {
    if (state.notifications.isEmpty) return;
    await _commit(
      state.copyWith(notifications: const []),
      action: 'delete',
      entityType: 'notification',
      entityId: 'all',
      description: 'Cleared notifications',
      audit: false,
    );
  }

  // -------------------------------------------------------------------------
  // Settings, setup, backup
  // -------------------------------------------------------------------------

  Future<void> updateSettings(AppSettings settings) async {
    await _commit(
      state.copyWith(settings: settings),
      action: 'update',
      entityType: 'settings',
      entityId: 'settings',
      description: 'Updated application settings',
    );
  }

  Future<void> initializeWorkspace({
    required String businessName,
    required String ownerName,
    required String ownerEmail,
    required String baseCurrency,
  }) async {
    final settings = state.settings.copyWith(
      businessName: businessName.trim().isEmpty ? 'Muallim Group' : businessName.trim(),
      ownerName: ownerName.trim(),
      ownerEmail: ownerEmail.trim(),
      baseCurrency: baseCurrency,
      setupCompleted: true,
    );
    final categories = state.categories.isEmpty
        ? AppState.defaultCategories()
        : state.categories;
    await _commit(
      state.copyWith(settings: settings, categories: categories),
      action: 'setup',
      entityType: 'settings',
      entityId: 'settings',
      description: 'Completed initial workspace setup for ${settings.businessName}',
    );
  }

  Future<String> exportBackupJson() async {
    final backup = await _repository.createBackup();
    return const JsonEncoder.withIndent('  ').convert(backup);
  }

  Future<void> restoreBackupJson(String source) async {
    dynamic decoded;
    try {
      decoded = jsonDecode(source);
    } catch (_) {
      throw const AppDataException('This file is not valid JSON.');
    }
    if (decoded is! Map) {
      throw const AppDataException('This file is not a valid Muallim Group backup.');
    }
    final restored = await _repository.restoreBackup(Map<String, dynamic>.from(decoded));
    state = restored;
  }

  Future<void> resetBusinessData() async {
    await _repository.clearBusinessData();
    final settings = state.settings.copyWith(setupCompleted: true);
    state = AppState(
      settings: settings,
      categories: AppState.defaultCategories(),
    );
    await _repository.save(state);
  }

  Future<void> addExchangeRateSilently(ExchangeRate rate) async {
    // Kept for setup flows/tests: same validation, no audit noise.
    if (rate.fromCurrency == rate.toCurrency || rate.rate <= 0) {
      throw const AppDataException('Invalid exchange rate.');
    }
    await _commit(
      state.copyWith(exchangeRates: [rate, ...state.exchangeRates]),
      action: 'create',
      entityType: 'exchangeRate',
      entityId: rate.id,
      description: 'Added exchange rate',
      audit: false,
    );
  }

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _dateLabel(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _money(double value) => value.toStringAsFixed(2);
}
