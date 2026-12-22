import 'dart:convert';

enum TransactionType { income, expense }

enum AttendanceStatus { present, absent, late, halfDay, leave }

enum LeaveStatus { pending, approved, rejected }

// ---------------------------------------------------------------------------
// JSON helpers
// ---------------------------------------------------------------------------

DateTime _date(Object? value, [DateTime? fallback]) {
  if (value is DateTime) return value;
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  return fallback ?? DateTime.fromMillisecondsSinceEpoch(0);
}

DateTime? _dateOrNull(Object? value) {
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

String _str(Object? value, [String fallback = '']) => value is String ? value : fallback;

double _dbl(Object? value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

double? _dblOrNull(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

int _int(Object? value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

bool _bool(Object? value, [bool fallback = false]) => value is bool ? value : fallback;

List<String> _stringList(Object? value) =>
    value is List ? value.whereType<String>().toList(growable: false) : const <String>[];

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  if (name is String) {
    for (final v in values) {
      if (v.name == name) return v;
    }
  }
  return fallback;
}

String formatDocumentSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

// ---------------------------------------------------------------------------
// Money
// ---------------------------------------------------------------------------

class MoneyTransaction {
  MoneyTransaction({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.currency,
    required this.date,
    required this.paymentMethod,
    required this.type,
    this.categoryId,
    this.description = '',
    this.attachment,
    this.attachmentDocumentId,
    this.exchangeRate = 1,
    this.baseCurrency = 'USD',
    double? baseAmount,
    this.deletedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : baseAmount = baseAmount ?? amount * exchangeRate,
        createdAt = createdAt ?? date,
        updatedAt = updatedAt ?? date;

  final String id;
  final String title;
  final String category;
  final String? categoryId;
  final double amount;
  final String currency;
  final DateTime date;
  final String paymentMethod;
  final TransactionType type;
  final String description;
  final String? attachment;
  final String? attachmentDocumentId;

  /// Exchange rate from [currency] to [baseCurrency] captured when the record
  /// was entered. Historical records never silently change.
  final double exchangeRate;
  final String baseCurrency;
  final double baseAmount;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  MoneyTransaction copyWith({
    String? title,
    String? category,
    String? categoryId,
    double? amount,
    String? currency,
    DateTime? date,
    String? paymentMethod,
    TransactionType? type,
    String? description,
    String? attachment,
    String? attachmentDocumentId,
    double? exchangeRate,
    String? baseCurrency,
    double? baseAmount,
    DateTime? deletedAt,
    DateTime? updatedAt,
  }) {
    return MoneyTransaction(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      date: date ?? this.date,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      type: type ?? this.type,
      description: description ?? this.description,
      attachment: attachment ?? this.attachment,
      attachmentDocumentId: attachmentDocumentId ?? this.attachmentDocumentId,
      exchangeRate: exchangeRate ?? this.exchangeRate,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      baseAmount: baseAmount ?? this.baseAmount,
      deletedAt: deletedAt ?? this.deletedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'categoryId': categoryId,
        'amount': amount,
        'currency': currency,
        'date': date.toIso8601String(),
        'paymentMethod': paymentMethod,
        'type': type.name,
        'description': description,
        'attachment': attachment,
        'attachmentDocumentId': attachmentDocumentId,
        'exchangeRate': exchangeRate,
        'baseCurrency': baseCurrency,
        'baseAmount': baseAmount,
        'deletedAt': deletedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory MoneyTransaction.fromJson(Map<String, dynamic> json) => MoneyTransaction(
        id: _str(json['id']),
        title: _str(json['title']),
        category: _str(json['category']),
        categoryId: json['categoryId'] as String?,
        amount: _dbl(json['amount']),
        currency: _str(json['currency'], 'USD'),
        date: _date(json['date']),
        paymentMethod: _str(json['paymentMethod'], 'Cash'),
        type: _enumByName(TransactionType.values, json['type'], TransactionType.expense),
        description: _str(json['description']),
        attachment: json['attachment'] as String?,
        attachmentDocumentId: json['attachmentDocumentId'] as String?,
        exchangeRate: _dbl(json['exchangeRate'], 1),
        baseCurrency: _str(json['baseCurrency'], 'USD'),
        baseAmount: _dblOrNull(json['baseAmount']),
        deletedAt: _dateOrNull(json['deletedAt']),
        createdAt: _dateOrNull(json['createdAt']),
        updatedAt: _dateOrNull(json['updatedAt']),
      );
}

class Category {
  Category({
    required this.id,
    required this.name,
    required this.type,
    this.isArchived = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  final String id;
  final String name;
  final TransactionType type;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  Category copyWith({String? name, TransactionType? type, bool? isArchived}) => Category(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        isArchived: isArchived ?? this.isArchived,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'isArchived': isArchived,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: _str(json['id']),
        name: _str(json['name']),
        type: _enumByName(TransactionType.values, json['type'], TransactionType.expense),
        isArchived: _bool(json['isArchived']),
        createdAt: _dateOrNull(json['createdAt']),
        updatedAt: _dateOrNull(json['updatedAt']),
      );
}

class Budget {
  Budget({
    required this.id,
    required this.name,
    required this.category,
    required this.amount,
    required this.currency,
    required this.startDate,
    required this.endDate,
    this.periodType = 'Monthly',
    this.categoryId,
    this.notes = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  final String id;
  final String name;
  final String category;
  final String? categoryId;
  final double amount;
  final String currency;
  final DateTime startDate;
  final DateTime endDate;
  final String periodType;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool isActiveOn(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(DateTime(startDate.year, startDate.month, startDate.day)) &&
        !day.isAfter(DateTime(endDate.year, endDate.month, endDate.day));
  }

  Budget copyWith({
    String? name,
    String? category,
    String? categoryId,
    double? amount,
    String? currency,
    DateTime? startDate,
    DateTime? endDate,
    String? periodType,
    String? notes,
  }) =>
      Budget(
        id: id,
        name: name ?? this.name,
        category: category ?? this.category,
        categoryId: categoryId ?? this.categoryId,
        amount: amount ?? this.amount,
        currency: currency ?? this.currency,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        periodType: periodType ?? this.periodType,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'categoryId': categoryId,
        'amount': amount,
        'currency': currency,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'periodType': periodType,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
        id: _str(json['id']),
        name: _str(json['name']),
        category: _str(json['category']),
        categoryId: json['categoryId'] as String?,
        amount: _dbl(json['amount']),
        currency: _str(json['currency'], 'USD'),
        startDate: _date(json['startDate']),
        endDate: _date(json['endDate']),
        periodType: _str(json['periodType'], 'Monthly'),
        notes: _str(json['notes']),
        createdAt: _dateOrNull(json['createdAt']),
        updatedAt: _dateOrNull(json['updatedAt']),
      );
}

// ---------------------------------------------------------------------------
// Company / people
// ---------------------------------------------------------------------------

class Employee {
  Employee({
    required this.id,
    required this.employeeId,
    required this.name,
    required this.designation,
    required this.department,
    required this.email,
    required this.phone,
    required this.address,
    required this.joiningDate,
    required this.baseSalary,
    required this.allowances,
    required this.deductions,
    required this.paymentMethod,
    required this.status,
    this.bankDetails = '',
    this.imageUrl,
    this.photoDocumentId,
    this.notes = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? joiningDate,
        updatedAt = updatedAt ?? joiningDate;

  final String id;
  final String employeeId;
  final String name;
  final String designation;
  final String department;
  final String email;
  final String phone;
  final String address;
  final DateTime joiningDate;
  final double baseSalary;
  final double allowances;
  final double deductions;
  final String paymentMethod;
  final String status;
  final String bankDetails;
  final String? imageUrl;
  final String? photoDocumentId;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get netSalary => baseSalary + allowances - deductions;

  Employee copyWith({
    String? name,
    String? employeeId,
    String? designation,
    String? department,
    String? email,
    String? phone,
    String? address,
    DateTime? joiningDate,
    double? baseSalary,
    double? allowances,
    double? deductions,
    String? paymentMethod,
    String? status,
    String? bankDetails,
    String? imageUrl,
    String? photoDocumentId,
    String? notes,
    DateTime? updatedAt,
  }) {
    return Employee(
      id: id,
      employeeId: employeeId ?? this.employeeId,
      name: name ?? this.name,
      designation: designation ?? this.designation,
      department: department ?? this.department,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      joiningDate: joiningDate ?? this.joiningDate,
      baseSalary: baseSalary ?? this.baseSalary,
      allowances: allowances ?? this.allowances,
      deductions: deductions ?? this.deductions,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      bankDetails: bankDetails ?? this.bankDetails,
      imageUrl: imageUrl ?? this.imageUrl,
      photoDocumentId: photoDocumentId ?? this.photoDocumentId,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'name': name,
        'designation': designation,
        'department': department,
        'email': email,
        'phone': phone,
        'address': address,
        'joiningDate': joiningDate.toIso8601String(),
        'baseSalary': baseSalary,
        'allowances': allowances,
        'deductions': deductions,
        'paymentMethod': paymentMethod,
        'status': status,
        'bankDetails': bankDetails,
        'imageUrl': imageUrl,
        'photoDocumentId': photoDocumentId,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Employee.fromJson(Map<String, dynamic> json) => Employee(
        id: _str(json['id']),
        employeeId: _str(json['employeeId']),
        name: _str(json['name']),
        designation: _str(json['designation']),
        department: _str(json['department']),
        email: _str(json['email']),
        phone: _str(json['phone']),
        address: _str(json['address']),
        joiningDate: _date(json['joiningDate']),
        baseSalary: _dbl(json['baseSalary']),
        allowances: _dbl(json['allowances']),
        deductions: _dbl(json['deductions']),
        paymentMethod: _str(json['paymentMethod'], 'Bank Transfer'),
        status: _str(json['status'], 'Active'),
        bankDetails: _str(json['bankDetails']),
        imageUrl: json['imageUrl'] as String?,
        photoDocumentId: json['photoDocumentId'] as String?,
        notes: _str(json['notes']),
        createdAt: _dateOrNull(json['createdAt']),
        updatedAt: _dateOrNull(json['updatedAt']),
      );
}

class AttendanceRecord {
  AttendanceRecord({
    required this.id,
    required this.employeeId,
    required this.date,
    required this.status,
    this.checkIn,
    this.checkOut,
    this.notes = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String employeeId;
  final DateTime date;
  final AttendanceStatus status;
  final String? checkIn;
  final String? checkOut;
  final String notes;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'date': date.toIso8601String(),
        'status': status.name,
        'checkIn': checkIn,
        'checkOut': checkOut,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) => AttendanceRecord(
        id: _str(json['id']),
        employeeId: _str(json['employeeId']),
        date: _date(json['date']),
        status: _enumByName(AttendanceStatus.values, json['status'], AttendanceStatus.present),
        checkIn: json['checkIn'] as String?,
        checkOut: json['checkOut'] as String?,
        notes: _str(json['notes']),
        createdAt: _dateOrNull(json['createdAt']),
      );
}

class LeaveRequest {
  LeaveRequest({
    required this.id,
    required this.employeeId,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.days,
    this.reason = '',
    this.status = LeaveStatus.pending,
    this.decidedBy,
    this.decidedAt,
    this.notes = '',
    DateTime? requestedAt,
  }) : requestedAt = requestedAt ?? DateTime.now();

  final String id;
  final String employeeId;
  final String leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final double days;
  final String reason;
  final LeaveStatus status;
  final String? decidedBy;
  final DateTime? decidedAt;
  final String notes;
  final DateTime requestedAt;

  LeaveRequest copyWith({
    LeaveStatus? status,
    String? decidedBy,
    DateTime? decidedAt,
    String? notes,
  }) =>
      LeaveRequest(
        id: id,
        employeeId: employeeId,
        leaveType: leaveType,
        startDate: startDate,
        endDate: endDate,
        days: days,
        reason: reason,
        status: status ?? this.status,
        decidedBy: decidedBy ?? this.decidedBy,
        decidedAt: decidedAt ?? this.decidedAt,
        notes: notes ?? this.notes,
        requestedAt: requestedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'leaveType': leaveType,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'days': days,
        'reason': reason,
        'status': status.name,
        'decidedBy': decidedBy,
        'decidedAt': decidedAt?.toIso8601String(),
        'notes': notes,
        'requestedAt': requestedAt.toIso8601String(),
      };

  factory LeaveRequest.fromJson(Map<String, dynamic> json) => LeaveRequest(
        id: _str(json['id']),
        employeeId: _str(json['employeeId']),
        leaveType: _str(json['leaveType'], 'Annual'),
        startDate: _date(json['startDate']),
        endDate: _date(json['endDate']),
        days: _dbl(json['days']),
        reason: _str(json['reason']),
        status: _enumByName(LeaveStatus.values, json['status'], LeaveStatus.pending),
        decidedBy: json['decidedBy'] as String?,
        decidedAt: _dateOrNull(json['decidedAt']),
        notes: _str(json['notes']),
        requestedAt: _dateOrNull(json['requestedAt']),
      );
}

// ---------------------------------------------------------------------------
// Payroll
// ---------------------------------------------------------------------------

class PayrollItem {
  PayrollItem({
    required this.id,
    required this.employeeId,
    required this.employeeCode,
    required this.employeeName,
    required this.baseSalary,
    this.allowances = 0,
    this.bonuses = 0,
    this.overtime = 0,
    this.deductions = 0,
    this.advances = 0,
    this.otherAdjustments = 0,
    double? netSalary,
    this.paidAmount = 0,
    this.notes = '',
  }) : netSalary = netSalary ??
            (baseSalary + allowances + bonuses + overtime - deductions - advances + otherAdjustments);

  final String id;
  final String employeeId;
  final String employeeCode;
  final String employeeName;
  final double baseSalary;
  final double allowances;
  final double bonuses;
  final double overtime;
  final double deductions;
  final double advances;
  final double otherAdjustments;
  final double netSalary;
  final double paidAmount;
  final String notes;

  double get calculatedNet =>
      baseSalary + allowances + bonuses + overtime - deductions - advances + otherAdjustments;

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'employeeCode': employeeCode,
        'employeeName': employeeName,
        'baseSalary': baseSalary,
        'allowances': allowances,
        'bonuses': bonuses,
        'overtime': overtime,
        'deductions': deductions,
        'advances': advances,
        'otherAdjustments': otherAdjustments,
        'netSalary': netSalary,
        'paidAmount': paidAmount,
        'notes': notes,
      };

  factory PayrollItem.fromJson(Map<String, dynamic> json) => PayrollItem(
        id: _str(json['id']),
        employeeId: _str(json['employeeId']),
        employeeCode: _str(json['employeeCode']),
        employeeName: _str(json['employeeName']),
        baseSalary: _dbl(json['baseSalary']),
        allowances: _dbl(json['allowances']),
        bonuses: _dbl(json['bonuses']),
        overtime: _dbl(json['overtime']),
        deductions: _dbl(json['deductions']),
        advances: _dbl(json['advances']),
        otherAdjustments: _dbl(json['otherAdjustments']),
        netSalary: _dblOrNull(json['netSalary']),
        paidAmount: _dbl(json['paidAmount']),
        notes: _str(json['notes']),
      );
}

class PayrollRecord {
  PayrollRecord({
    required this.id,
    required this.period,
    required this.periodStart,
    required this.periodEnd,
    required this.date,
    required this.status,
    required this.totalEmployees,
    required this.grossSalary,
    required this.totalDeductions,
    required this.netPayroll,
    required this.paidAmount,
    this.totalBonuses = 0,
    this.totalOvertime = 0,
    this.totalAdvances = 0,
    this.approvedAt,
    this.approvedBy,
    this.sourceDocumentId,
    this.baseCurrency = 'USD',
    this.exchangeRate = 1,
    this.notes = '',
    this.items = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? date,
        updatedAt = updatedAt ?? date;

  final String id;
  final String period;
  final DateTime periodStart;
  final DateTime periodEnd;
  final DateTime date;
  final String status;
  final int totalEmployees;
  final double grossSalary;
  final double totalDeductions;
  final double totalBonuses;
  final double totalOvertime;
  final double totalAdvances;
  final double netPayroll;
  final double paidAmount;
  final DateTime? approvedAt;
  final String? approvedBy;
  final String? sourceDocumentId;
  final String baseCurrency;
  final double exchangeRate;
  final String notes;
  final List<PayrollItem> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get pendingAmount => netPayroll - paidAmount;
  double get baseNetPayroll => netPayroll * exchangeRate;

  PayrollRecord copyWith({
    String? status,
    double? paidAmount,
    DateTime? approvedAt,
    String? approvedBy,
    String? notes,
    DateTime? updatedAt,
  }) =>
      PayrollRecord(
        id: id,
        period: period,
        periodStart: periodStart,
        periodEnd: periodEnd,
        date: date,
        status: status ?? this.status,
        totalEmployees: totalEmployees,
        grossSalary: grossSalary,
        totalDeductions: totalDeductions,
        totalBonuses: totalBonuses,
        totalOvertime: totalOvertime,
        totalAdvances: totalAdvances,
        netPayroll: netPayroll,
        paidAmount: paidAmount ?? this.paidAmount,
        approvedAt: approvedAt ?? this.approvedAt,
        approvedBy: approvedBy ?? this.approvedBy,
        sourceDocumentId: sourceDocumentId,
        baseCurrency: baseCurrency,
        exchangeRate: exchangeRate,
        notes: notes ?? this.notes,
        items: items,
        createdAt: createdAt,
        updatedAt: updatedAt ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'period': period,
        'periodStart': periodStart.toIso8601String(),
        'periodEnd': periodEnd.toIso8601String(),
        'date': date.toIso8601String(),
        'status': status,
        'totalEmployees': totalEmployees,
        'grossSalary': grossSalary,
        'totalDeductions': totalDeductions,
        'totalBonuses': totalBonuses,
        'totalOvertime': totalOvertime,
        'totalAdvances': totalAdvances,
        'netPayroll': netPayroll,
        'paidAmount': paidAmount,
        'approvedAt': approvedAt?.toIso8601String(),
        'approvedBy': approvedBy,
        'sourceDocumentId': sourceDocumentId,
        'baseCurrency': baseCurrency,
        'exchangeRate': exchangeRate,
        'notes': notes,
        'items': items.map((e) => e.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory PayrollRecord.fromJson(Map<String, dynamic> json) => PayrollRecord(
        id: _str(json['id']),
        period: _str(json['period']),
        periodStart: _date(json['periodStart']),
        periodEnd: _date(json['periodEnd']),
        date: _date(json['date']),
        status: _str(json['status'], 'Approved'),
        totalEmployees: _int(json['totalEmployees']),
        grossSalary: _dbl(json['grossSalary']),
        totalDeductions: _dbl(json['totalDeductions']),
        totalBonuses: _dbl(json['totalBonuses']),
        totalOvertime: _dbl(json['totalOvertime']),
        totalAdvances: _dbl(json['totalAdvances']),
        netPayroll: _dbl(json['netPayroll']),
        paidAmount: _dbl(json['paidAmount']),
        approvedAt: _dateOrNull(json['approvedAt']),
        approvedBy: json['approvedBy'] as String?,
        sourceDocumentId: json['sourceDocumentId'] as String?,
        baseCurrency: _str(json['baseCurrency'], 'USD'),
        exchangeRate: _dbl(json['exchangeRate'], 1),
        notes: _str(json['notes']),
        items: (json['items'] as List?)
                ?.whereType<Map>()
                .map((e) => PayrollItem.fromJson(Map<String, dynamic>.from(e)))
                .toList() ??
            const [],
        createdAt: _dateOrNull(json['createdAt']),
        updatedAt: _dateOrNull(json['updatedAt']),
      );
}

class PayrollExtractionRow {
  PayrollExtractionRow({
    required this.employeeName,
    required this.employeeId,
    required this.baseSalary,
    required this.allowances,
    required this.deductions,
    required this.matched,
    this.employeeRecordId,
    this.bonuses = 0,
    this.overtime = 0,
    this.advances = 0,
    this.notes = '',
    this.uncertain = false,
    this.rawText = '',
  });

  final String employeeName;
  final String employeeId;
  final String? employeeRecordId;
  double baseSalary;
  double allowances;
  double bonuses;
  double overtime;
  double deductions;
  double advances;
  bool matched;
  bool uncertain;
  String notes;
  String rawText;

  double get netSalary =>
      baseSalary + allowances + bonuses + overtime - deductions - advances;
}

// ---------------------------------------------------------------------------
// Trading
// ---------------------------------------------------------------------------

class Vehicle {
  Vehicle({
    required this.id,
    required this.make,
    required this.model,
    required this.year,
    required this.chassisNumber,
    required this.purchasePrice,
    required this.currency,
    required this.auctionFees,
    required this.japanTransport,
    required this.exportFees,
    required this.shippingCost,
    required this.customs,
    required this.clearance,
    required this.irelandTransport,
    required this.otherCosts,
    required this.status,
    required this.containerNumber,
    required this.purchaseDate,
    this.sellingPrice,
    this.sellingDate,
    this.buyerName = '',
    this.buyerContact = '',
    this.paymentStatus = '',
    this.salePaymentMethod = '',
    this.saleNotes = '',
    this.imageUrl,
    this.photoDocumentId,
    this.notes = '',
    this.exchangeRate = 1,
    this.baseCurrency = 'USD',
    double? baseTotalCost,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : baseTotalCost = baseTotalCost ??
            (purchasePrice +
                    auctionFees +
                    japanTransport +
                    exportFees +
                    shippingCost +
                    customs +
                    clearance +
                    irelandTransport +
                    otherCosts) *
                exchangeRate,
        createdAt = createdAt ?? purchaseDate,
        updatedAt = updatedAt ?? purchaseDate;

  final String id;
  final String make;
  final String model;
  final int year;
  final String chassisNumber;
  final double purchasePrice;
  final String currency;
  final double auctionFees;
  final double japanTransport;
  final double exportFees;
  final double shippingCost;
  final double customs;
  final double clearance;
  final double irelandTransport;
  final double otherCosts;
  final String status;
  final String containerNumber;
  final DateTime purchaseDate;
  final double? sellingPrice;
  final DateTime? sellingDate;
  final String buyerName;
  final String buyerContact;
  final String paymentStatus;
  final String salePaymentMethod;
  final String saleNotes;
  final String? imageUrl;
  final String? photoDocumentId;
  final String notes;
  final double exchangeRate;
  final String baseCurrency;
  final double baseTotalCost;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get totalCost =>
      purchasePrice +
      auctionFees +
      japanTransport +
      exportFees +
      shippingCost +
      customs +
      clearance +
      irelandTransport +
      otherCosts;
  double? get profit => sellingPrice == null ? null : sellingPrice! - totalCost;
  double? get profitMargin =>
      sellingPrice == null || sellingPrice == 0 || totalCost == 0
          ? null
          : (profit! / totalCost) * 100;
  bool get isSold => status.toLowerCase() == 'sold' && sellingPrice != null;
  String get title => '$make $model $year';

  Map<String, dynamic> toJson() => {
        'id': id,
        'make': make,
        'model': model,
        'year': year,
        'chassisNumber': chassisNumber,
        'purchasePrice': purchasePrice,
        'currency': currency,
        'auctionFees': auctionFees,
        'japanTransport': japanTransport,
        'exportFees': exportFees,
        'shippingCost': shippingCost,
        'customs': customs,
        'clearance': clearance,
        'irelandTransport': irelandTransport,
        'otherCosts': otherCosts,
        'status': status,
        'containerNumber': containerNumber,
        'purchaseDate': purchaseDate.toIso8601String(),
        'sellingPrice': sellingPrice,
        'sellingDate': sellingDate?.toIso8601String(),
        'buyerName': buyerName,
        'buyerContact': buyerContact,
        'paymentStatus': paymentStatus,
        'salePaymentMethod': salePaymentMethod,
        'saleNotes': saleNotes,
        'imageUrl': imageUrl,
        'photoDocumentId': photoDocumentId,
        'notes': notes,
        'exchangeRate': exchangeRate,
        'baseCurrency': baseCurrency,
        'baseTotalCost': baseTotalCost,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
        id: _str(json['id']),
        make: _str(json['make']),
        model: _str(json['model']),
        year: _int(json['year'], 2000),
        chassisNumber: _str(json['chassisNumber']),
        purchasePrice: _dbl(json['purchasePrice']),
        currency: _str(json['currency'], 'USD'),
        auctionFees: _dbl(json['auctionFees']),
        japanTransport: _dbl(json['japanTransport']),
        exportFees: _dbl(json['exportFees']),
        shippingCost: _dbl(json['shippingCost']),
        customs: _dbl(json['customs']),
        clearance: _dbl(json['clearance']),
        irelandTransport: _dbl(json['irelandTransport']),
        otherCosts: _dbl(json['otherCosts']),
        status: _str(json['status'], 'Purchased'),
        containerNumber: _str(json['containerNumber']),
        purchaseDate: _date(json['purchaseDate']),
        sellingPrice: _dblOrNull(json['sellingPrice']),
        sellingDate: _dateOrNull(json['sellingDate']),
        buyerName: _str(json['buyerName']),
        buyerContact: _str(json['buyerContact']),
        paymentStatus: _str(json['paymentStatus']),
        salePaymentMethod: _str(json['salePaymentMethod']),
        saleNotes: _str(json['saleNotes']),
        imageUrl: json['imageUrl'] as String?,
        photoDocumentId: json['photoDocumentId'] as String?,
        notes: _str(json['notes']),
        exchangeRate: _dbl(json['exchangeRate'], 1),
        baseCurrency: _str(json['baseCurrency'], 'USD'),
        baseTotalCost: _dblOrNull(json['baseTotalCost']),
        createdAt: _dateOrNull(json['createdAt']),
        updatedAt: _dateOrNull(json['updatedAt']),
      );
}

class VehicleExpense {
  VehicleExpense({
    required this.id,
    required this.vehicleId,
    required this.category,
    required this.description,
    required this.amount,
    required this.currency,
    required this.date,
    required this.paymentMethod,
    this.notes = '',
    this.receipt,
    this.receiptDocumentId,
    this.exchangeRate = 1,
    this.baseCurrency = 'USD',
    double? baseAmount,
    this.deletedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : baseAmount = baseAmount ?? amount * exchangeRate,
        createdAt = createdAt ?? date,
        updatedAt = updatedAt ?? date;

  final String id;
  final String vehicleId;
  final String category;
  final String description;
  final double amount;
  final String currency;
  final DateTime date;
  final String paymentMethod;
  final String notes;
  final String? receipt;
  final String? receiptDocumentId;
  final double exchangeRate;
  final String baseCurrency;
  final double baseAmount;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'vehicleId': vehicleId,
        'category': category,
        'description': description,
        'amount': amount,
        'currency': currency,
        'date': date.toIso8601String(),
        'paymentMethod': paymentMethod,
        'notes': notes,
        'receipt': receipt,
        'receiptDocumentId': receiptDocumentId,
        'exchangeRate': exchangeRate,
        'baseCurrency': baseCurrency,
        'baseAmount': baseAmount,
        'deletedAt': deletedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory VehicleExpense.fromJson(Map<String, dynamic> json) => VehicleExpense(
        id: _str(json['id']),
        vehicleId: _str(json['vehicleId']),
        category: _str(json['category']),
        description: _str(json['description']),
        amount: _dbl(json['amount']),
        currency: _str(json['currency'], 'USD'),
        date: _date(json['date']),
        paymentMethod: _str(json['paymentMethod'], 'Cash'),
        notes: _str(json['notes']),
        receipt: json['receipt'] as String?,
        receiptDocumentId: json['receiptDocumentId'] as String?,
        exchangeRate: _dbl(json['exchangeRate'], 1),
        baseCurrency: _str(json['baseCurrency'], 'USD'),
        baseAmount: _dblOrNull(json['baseAmount']),
        deletedAt: _dateOrNull(json['deletedAt']),
        createdAt: _dateOrNull(json['createdAt']),
        updatedAt: _dateOrNull(json['updatedAt']),
      );
}

class ShippingContainer {
  ShippingContainer({
    required this.id,
    required this.containerNumber,
    required this.shippingCompany,
    required this.departurePort,
    required this.destinationPort,
    required this.departureDate,
    required this.estimatedArrival,
    this.actualArrival,
    required this.containerCost,
    required this.currency,
    required this.status,
    required this.vehicleIds,
    this.notes = '',
    this.exchangeRate = 1,
    this.baseCurrency = 'USD',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? departureDate,
        updatedAt = updatedAt ?? departureDate;

  final String id;
  final String containerNumber;
  final String shippingCompany;
  final String departurePort;
  final String destinationPort;
  final DateTime departureDate;
  final DateTime estimatedArrival;
  final DateTime? actualArrival;
  final double containerCost;
  final String currency;
  final String status;
  final List<String> vehicleIds;
  final String notes;
  final double exchangeRate;
  final String baseCurrency;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'containerNumber': containerNumber,
        'shippingCompany': shippingCompany,
        'departurePort': departurePort,
        'destinationPort': destinationPort,
        'departureDate': departureDate.toIso8601String(),
        'estimatedArrival': estimatedArrival.toIso8601String(),
        'actualArrival': actualArrival?.toIso8601String(),
        'containerCost': containerCost,
        'currency': currency,
        'status': status,
        'vehicleIds': vehicleIds,
        'notes': notes,
        'exchangeRate': exchangeRate,
        'baseCurrency': baseCurrency,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ShippingContainer.fromJson(Map<String, dynamic> json) => ShippingContainer(
        id: _str(json['id']),
        containerNumber: _str(json['containerNumber']),
        shippingCompany: _str(json['shippingCompany']),
        departurePort: _str(json['departurePort']),
        destinationPort: _str(json['destinationPort']),
        departureDate: _date(json['departureDate']),
        estimatedArrival: _date(json['estimatedArrival']),
        actualArrival: _dateOrNull(json['actualArrival']),
        containerCost: _dbl(json['containerCost']),
        currency: _str(json['currency'], 'USD'),
        status: _str(json['status'], 'At Japan Port'),
        vehicleIds: _stringList(json['vehicleIds']),
        notes: _str(json['notes']),
        exchangeRate: _dbl(json['exchangeRate'], 1),
        baseCurrency: _str(json['baseCurrency'], 'USD'),
        createdAt: _dateOrNull(json['createdAt']),
        updatedAt: _dateOrNull(json['updatedAt']),
      );
}

// ---------------------------------------------------------------------------
// Documents / notifications / audit / currency / settings
// ---------------------------------------------------------------------------

class AppDocument {
  AppDocument({
    required this.id,
    required this.name,
    required this.extension,
    this.mimeType = 'application/octet-stream',
    required this.sizeBytes,
    required this.category,
    required this.date,
    this.linkedEntityType,
    this.linkedEntityId,
    this.bytesBase64,
    this.notes = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? date;

  final String id;
  final String name;
  final String extension;
  final String mimeType;
  final int sizeBytes;
  final String category;
  final DateTime date;
  final String? linkedEntityType;
  final String? linkedEntityId;
  final String? bytesBase64;
  final String notes;
  final DateTime createdAt;

  String get type => extension.toUpperCase();
  String get size => formatDocumentSize(sizeBytes);
  bool get hasBytes => bytesBase64 != null && bytesBase64!.isNotEmpty;
  bool get isPdf => extension.toLowerCase() == 'pdf';
  bool get isImage => const ['png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp'].contains(extension.toLowerCase());

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'extension': extension,
        'mimeType': mimeType,
        'sizeBytes': sizeBytes,
        'category': category,
        'date': date.toIso8601String(),
        'linkedEntityType': linkedEntityType,
        'linkedEntityId': linkedEntityId,
        'bytesBase64': bytesBase64,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppDocument.fromJson(Map<String, dynamic> json) => AppDocument(
        id: _str(json['id']),
        name: _str(json['name']),
        extension: _str(json['extension'], _str(json['type'], 'FILE')).toLowerCase(),
        mimeType: _str(json['mimeType'], 'application/octet-stream'),
        sizeBytes: _int(json['sizeBytes']),
        category: _str(json['category'], 'Company Documents'),
        date: _date(json['date']),
        linkedEntityType: json['linkedEntityType'] as String?,
        linkedEntityId: json['linkedEntityId'] as String?,
        bytesBase64: json['bytesBase64'] as String?,
        notes: _str(json['notes']),
        createdAt: _dateOrNull(json['createdAt']),
      );
}

// ---------------------------------------------------------------------------
// Personal Statement & File Table Scan Models
// ---------------------------------------------------------------------------

class ScannedTable {
  ScannedTable({
    required this.name,
    required this.headers,
    required this.rows,
  });

  final String name;
  final List<String> headers;
  final List<List<String>> rows;

  Map<String, dynamic> toJson() => {
        'name': name,
        'headers': headers,
        'rows': rows,
      };

  factory ScannedTable.fromJson(Map<String, dynamic> json) {
    final rawHeaders = json['headers'];
    final headers = rawHeaders is List
        ? rawHeaders.map((e) => e?.toString() ?? '').toList(growable: false)
        : const <String>[];
    final rawRows = json['rows'];
    final rows = rawRows is List
        ? rawRows
            .whereType<List>()
            .map((row) => row.map((cell) => cell?.toString() ?? '').toList(growable: false))
            .toList(growable: false)
        : const <List<String>>[];
    return ScannedTable(
      name: _str(json['name'], 'Table'),
      headers: headers,
      rows: rows,
    );
  }
}

class ScannedTransactionItem {
  ScannedTransactionItem({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.type,
    required this.date,
    this.taxAmount = 0,
    this.isTax = false,
    this.paymentMethod = 'Bank',
    this.currency = 'USD',
    this.notes = '',
    this.tableName = 'Table 1',
    this.rowNumber = 1,
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final double taxAmount;
  final bool isTax;
  final TransactionType type;
  final DateTime date;
  final String paymentMethod;
  final String currency;
  final String notes;
  final String tableName;
  final int rowNumber;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'amount': amount,
        'taxAmount': taxAmount,
        'isTax': isTax,
        'type': type.name,
        'date': date.toIso8601String(),
        'paymentMethod': paymentMethod,
        'currency': currency,
        'notes': notes,
        'tableName': tableName,
        'rowNumber': rowNumber,
      };

  factory ScannedTransactionItem.fromJson(Map<String, dynamic> json) => ScannedTransactionItem(
        id: _str(json['id']),
        title: _str(json['title']),
        category: _str(json['category'], 'Other'),
        amount: _dbl(json['amount']),
        taxAmount: _dbl(json['taxAmount']),
        isTax: _bool(json['isTax']),
        type: _enumByName(TransactionType.values, json['type'], TransactionType.expense),
        date: _date(json['date']),
        paymentMethod: _str(json['paymentMethod'], 'Bank'),
        currency: _str(json['currency'], 'USD'),
        notes: _str(json['notes']),
        tableName: _str(json['tableName'], 'Table 1'),
        rowNumber: _int(json['rowNumber'], 1),
      );
}

class PersonalStatementRecord {
  PersonalStatementRecord({
    required this.id,
    required this.documentId,
    required this.fileName,
    required this.extension,
    this.mimeType = 'application/octet-stream',
    required this.sizeBytes,
    required this.uploadedAt,
    this.currency = 'USD',
    this.status = 'scanned',
    this.statusNote = '',
    this.totalIncome = 0,
    this.totalExpense = 0,
    this.totalTax = 0,
    this.subtotalAmount = 0,
    this.calculationChecks = const [],
    this.tables = const [],
    this.items = const [],
    this.importedToLedger = false,
  });

  final String id;
  final String documentId;
  final String fileName;
  final String extension;
  final String mimeType;
  final int sizeBytes;
  final DateTime uploadedAt;
  final String currency;
  final String status;
  final String statusNote;
  final double totalIncome;
  final double totalExpense;
  final double totalTax;
  final double subtotalAmount;
  final List<String> calculationChecks;
  final List<ScannedTable> tables;
  final List<ScannedTransactionItem> items;
  final bool importedToLedger;

  double get netAmount => totalIncome - totalExpense;
  String get typeLabel => extension.toUpperCase();
  String get sizeLabel => formatDocumentSize(sizeBytes);
  List<ScannedTransactionItem> get expenseItems =>
      items.where((i) => i.type == TransactionType.expense).toList(growable: false);
  List<ScannedTransactionItem> get incomeItems =>
      items.where((i) => i.type == TransactionType.income).toList(growable: false);
  List<ScannedTransactionItem> get taxItems =>
      items.where((i) => i.isTax || i.taxAmount > 0).toList(growable: false);

  PersonalStatementRecord copyWith({
    String? status,
    String? statusNote,
    double? totalIncome,
    double? totalExpense,
    double? totalTax,
    double? subtotalAmount,
    List<String>? calculationChecks,
    List<ScannedTable>? tables,
    List<ScannedTransactionItem>? items,
    bool? importedToLedger,
  }) =>
      PersonalStatementRecord(
        id: id,
        documentId: documentId,
        fileName: fileName,
        extension: extension,
        mimeType: mimeType,
        sizeBytes: sizeBytes,
        uploadedAt: uploadedAt,
        currency: currency,
        status: status ?? this.status,
        statusNote: statusNote ?? this.statusNote,
        totalIncome: totalIncome ?? this.totalIncome,
        totalExpense: totalExpense ?? this.totalExpense,
        totalTax: totalTax ?? this.totalTax,
        subtotalAmount: subtotalAmount ?? this.subtotalAmount,
        calculationChecks: calculationChecks ?? this.calculationChecks,
        tables: tables ?? this.tables,
        items: items ?? this.items,
        importedToLedger: importedToLedger ?? this.importedToLedger,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'documentId': documentId,
        'fileName': fileName,
        'extension': extension,
        'mimeType': mimeType,
        'sizeBytes': sizeBytes,
        'uploadedAt': uploadedAt.toIso8601String(),
        'currency': currency,
        'status': status,
        'statusNote': statusNote,
        'totalIncome': totalIncome,
        'totalExpense': totalExpense,
        'totalTax': totalTax,
        'subtotalAmount': subtotalAmount,
        'calculationChecks': calculationChecks,
        'tables': tables.map((e) => e.toJson()).toList(),
        'items': items.map((e) => e.toJson()).toList(),
        'importedToLedger': importedToLedger,
      };

  factory PersonalStatementRecord.fromJson(Map<String, dynamic> json) => PersonalStatementRecord(
        id: _str(json['id']),
        documentId: _str(json['documentId']),
        fileName: _str(json['fileName']),
        extension: _str(json['extension'], 'file').toLowerCase(),
        mimeType: _str(json['mimeType'], 'application/octet-stream'),
        sizeBytes: _int(json['sizeBytes']),
        uploadedAt: _date(json['uploadedAt']),
        currency: _str(json['currency'], 'USD'),
        status: _str(json['status'], 'scanned'),
        statusNote: _str(json['statusNote']),
        totalIncome: _dbl(json['totalIncome']),
        totalExpense: _dbl(json['totalExpense']),
        totalTax: _dbl(json['totalTax']),
        subtotalAmount: _dbl(json['subtotalAmount']),
        calculationChecks: _stringList(json['calculationChecks']),
        tables: (json['tables'] is List)
            ? (json['tables'] as List)
                .whereType<Map>()
                .map((e) => ScannedTable.fromJson(Map<String, dynamic>.from(e)))
                .toList(growable: false)
            : const [],
        items: (json['items'] is List)
            ? (json['items'] as List)
                .whereType<Map>()
                .map((e) => ScannedTransactionItem.fromJson(Map<String, dynamic>.from(e)))
                .toList(growable: false)
            : const [],
        importedToLedger: _bool(json['importedToLedger']),
      );
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.date,
    this.read = false,
    this.type = 'general',
    this.entityType,
    this.entityId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? date;

  final String id;
  final String title;
  final String message;
  final DateTime date;
  final bool read;
  final String type;
  final String? entityType;
  final String? entityId;
  final DateTime createdAt;

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        title: title,
        message: message,
        date: date,
        read: read ?? this.read,
        type: type,
        entityType: entityType,
        entityId: entityId,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'date': date.toIso8601String(),
        'read': read,
        'type': type,
        'entityType': entityType,
        'entityId': entityId,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: _str(json['id']),
        title: _str(json['title']),
        message: _str(json['message']),
        date: _date(json['date']),
        read: _bool(json['read']),
        type: _str(json['type'], 'general'),
        entityType: json['entityType'] as String?,
        entityId: json['entityId'] as String?,
        createdAt: _dateOrNull(json['createdAt']),
      );
}

class AuditLog {
  AuditLog({
    required this.id,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.description,
    required this.actor,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  final String id;
  final String action;
  final String entityType;
  final String entityId;
  final String description;
  final String actor;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'id': id,
        'action': action,
        'entityType': entityType,
        'entityId': entityId,
        'description': description,
        'actor': actor,
        'timestamp': timestamp.toIso8601String(),
      };

  factory AuditLog.fromJson(Map<String, dynamic> json) => AuditLog(
        id: _str(json['id']),
        action: _str(json['action']),
        entityType: _str(json['entityType']),
        entityId: _str(json['entityId']),
        description: _str(json['description']),
        actor: _str(json['actor']),
        timestamp: _dateOrNull(json['timestamp']),
      );
}

class ExchangeRate {
  ExchangeRate({
    required this.id,
    required this.fromCurrency,
    required this.toCurrency,
    required this.rate,
    required this.effectiveDate,
    this.note = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? effectiveDate;

  final String id;
  final String fromCurrency;
  final String toCurrency;
  final double rate;
  final DateTime effectiveDate;
  final String note;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fromCurrency': fromCurrency,
        'toCurrency': toCurrency,
        'rate': rate,
        'effectiveDate': effectiveDate.toIso8601String(),
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ExchangeRate.fromJson(Map<String, dynamic> json) => ExchangeRate(
        id: _str(json['id']),
        fromCurrency: _str(json['fromCurrency'], 'USD'),
        toCurrency: _str(json['toCurrency'], 'USD'),
        rate: _dbl(json['rate'], 1),
        effectiveDate: _date(json['effectiveDate']),
        note: _str(json['note']),
        createdAt: _dateOrNull(json['createdAt']),
      );
}

class AppSettings {
  AppSettings({
    this.businessName = 'Muallim Group',
    this.tagline = 'Manage. Grow. Succeed.',
    this.businessType = 'Business & Trading Management',
    this.ownerName = '',
    this.ownerEmail = '',
    this.ownerPhone = '',
    this.address = '',
    this.city = '',
    this.country = '',
    this.baseCurrency = 'USD',
    this.showOriginalCurrency = true,
    this.payrollReminders = true,
    this.shipmentUpdates = true,
    this.expenseAlerts = true,
    this.weeklyReports = false,
    this.biometricEnabled = false,
    this.setupCompleted = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  final String businessName;
  final String tagline;
  final String businessType;
  final String ownerName;
  final String ownerEmail;
  final String ownerPhone;
  final String address;
  final String city;
  final String country;
  final String baseCurrency;
  final bool showOriginalCurrency;
  final bool payrollReminders;
  final bool shipmentUpdates;
  final bool expenseAlerts;
  final bool weeklyReports;
  final bool biometricEnabled;
  final bool setupCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  AppSettings copyWith({
    String? businessName,
    String? tagline,
    String? businessType,
    String? ownerName,
    String? ownerEmail,
    String? ownerPhone,
    String? address,
    String? city,
    String? country,
    String? baseCurrency,
    bool? showOriginalCurrency,
    bool? payrollReminders,
    bool? shipmentUpdates,
    bool? expenseAlerts,
    bool? weeklyReports,
    bool? biometricEnabled,
    bool? setupCompleted,
  }) =>
      AppSettings(
        businessName: businessName ?? this.businessName,
        tagline: tagline ?? this.tagline,
        businessType: businessType ?? this.businessType,
        ownerName: ownerName ?? this.ownerName,
        ownerEmail: ownerEmail ?? this.ownerEmail,
        ownerPhone: ownerPhone ?? this.ownerPhone,
        address: address ?? this.address,
        city: city ?? this.city,
        country: country ?? this.country,
        baseCurrency: baseCurrency ?? this.baseCurrency,
        showOriginalCurrency: showOriginalCurrency ?? this.showOriginalCurrency,
        payrollReminders: payrollReminders ?? this.payrollReminders,
        shipmentUpdates: shipmentUpdates ?? this.shipmentUpdates,
        expenseAlerts: expenseAlerts ?? this.expenseAlerts,
        weeklyReports: weeklyReports ?? this.weeklyReports,
        biometricEnabled: biometricEnabled ?? this.biometricEnabled,
        setupCompleted: setupCompleted ?? this.setupCompleted,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'businessName': businessName,
        'tagline': tagline,
        'businessType': businessType,
        'ownerName': ownerName,
        'ownerEmail': ownerEmail,
        'ownerPhone': ownerPhone,
        'address': address,
        'city': city,
        'country': country,
        'baseCurrency': baseCurrency,
        'showOriginalCurrency': showOriginalCurrency,
        'payrollReminders': payrollReminders,
        'shipmentUpdates': shipmentUpdates,
        'expenseAlerts': expenseAlerts,
        'weeklyReports': weeklyReports,
        'biometricEnabled': biometricEnabled,
        'setupCompleted': setupCompleted,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        businessName: _str(json['businessName'], 'Muallim Group'),
        tagline: _str(json['tagline'], 'Manage. Grow. Succeed.'),
        businessType: _str(json['businessType'], 'Business & Trading Management'),
        ownerName: _str(json['ownerName']),
        ownerEmail: _str(json['ownerEmail']),
        ownerPhone: _str(json['ownerPhone']),
        address: _str(json['address']),
        city: _str(json['city']),
        country: _str(json['country']),
        baseCurrency: _str(json['baseCurrency'], 'USD'),
        showOriginalCurrency: _bool(json['showOriginalCurrency'], true),
        payrollReminders: _bool(json['payrollReminders'], true),
        shipmentUpdates: _bool(json['shipmentUpdates'], true),
        expenseAlerts: _bool(json['expenseAlerts'], true),
        weeklyReports: _bool(json['weeklyReports']),
        biometricEnabled: _bool(json['biometricEnabled']),
        setupCompleted: _bool(json['setupCompleted']),
        createdAt: _dateOrNull(json['createdAt']),
        updatedAt: _dateOrNull(json['updatedAt']),
      );
}

class AppState {
  AppState({
    this.personalTransactions = const [],
    this.companyTransactions = const [],
    this.archivedPersonalTransactions = const [],
    this.archivedCompanyTransactions = const [],
    this.archivedVehicleExpenses = const [],
    this.categories = const [],
    this.budgets = const [],
    this.employees = const [],
    this.attendance = const [],
    this.leaveRequests = const [],
    this.payrollRecords = const [],
    this.vehicles = const [],
    this.vehicleExpenses = const [],
    this.containers = const [],
    this.documents = const [],
    this.personalStatements = const [],
    this.notifications = const [],
    this.exchangeRates = const [],
    this.auditLogs = const [],
    AppSettings? settings,
  }) : settings = settings ?? AppSettings();

  final List<MoneyTransaction> personalTransactions;
  final List<MoneyTransaction> companyTransactions;
  final List<MoneyTransaction> archivedPersonalTransactions;
  final List<MoneyTransaction> archivedCompanyTransactions;
  final List<VehicleExpense> archivedVehicleExpenses;
  final List<Category> categories;
  final List<Budget> budgets;
  final List<Employee> employees;
  final List<AttendanceRecord> attendance;
  final List<LeaveRequest> leaveRequests;
  final List<PayrollRecord> payrollRecords;
  final List<Vehicle> vehicles;
  final List<VehicleExpense> vehicleExpenses;
  final List<ShippingContainer> containers;
  final List<AppDocument> documents;
  final List<PersonalStatementRecord> personalStatements;
  final List<AppNotification> notifications;
  final List<ExchangeRate> exchangeRates;
  final List<AuditLog> auditLogs;
  final AppSettings settings;

  List<MoneyTransaction> get allTransactions =>
      [...personalTransactions, ...companyTransactions];

  AppState copyWith({
    List<MoneyTransaction>? personalTransactions,
    List<MoneyTransaction>? companyTransactions,
    List<MoneyTransaction>? archivedPersonalTransactions,
    List<MoneyTransaction>? archivedCompanyTransactions,
    List<VehicleExpense>? archivedVehicleExpenses,
    List<Category>? categories,
    List<Budget>? budgets,
    List<Employee>? employees,
    List<AttendanceRecord>? attendance,
    List<LeaveRequest>? leaveRequests,
    List<PayrollRecord>? payrollRecords,
    List<Vehicle>? vehicles,
    List<VehicleExpense>? vehicleExpenses,
    List<ShippingContainer>? containers,
    List<AppDocument>? documents,
    List<PersonalStatementRecord>? personalStatements,
    List<AppNotification>? notifications,
    List<ExchangeRate>? exchangeRates,
    List<AuditLog>? auditLogs,
    AppSettings? settings,
  }) {
    return AppState(
      personalTransactions: personalTransactions ?? this.personalTransactions,
      companyTransactions: companyTransactions ?? this.companyTransactions,
      archivedPersonalTransactions:
          archivedPersonalTransactions ?? this.archivedPersonalTransactions,
      archivedCompanyTransactions:
          archivedCompanyTransactions ?? this.archivedCompanyTransactions,
      archivedVehicleExpenses: archivedVehicleExpenses ?? this.archivedVehicleExpenses,
      categories: categories ?? this.categories,
      budgets: budgets ?? this.budgets,
      employees: employees ?? this.employees,
      attendance: attendance ?? this.attendance,
      leaveRequests: leaveRequests ?? this.leaveRequests,
      payrollRecords: payrollRecords ?? this.payrollRecords,
      vehicles: vehicles ?? this.vehicles,
      vehicleExpenses: vehicleExpenses ?? this.vehicleExpenses,
      containers: containers ?? this.containers,
      documents: documents ?? this.documents,
      personalStatements: personalStatements ?? this.personalStatements,
      notifications: notifications ?? this.notifications,
      exchangeRates: exchangeRates ?? this.exchangeRates,
      auditLogs: auditLogs ?? this.auditLogs,
      settings: settings ?? this.settings,
    );
  }

  Map<String, dynamic> toJson() => {
        'personalTransactions': personalTransactions.map((e) => e.toJson()).toList(),
        'companyTransactions': companyTransactions.map((e) => e.toJson()).toList(),
        'archivedPersonalTransactions': archivedPersonalTransactions.map((e) => e.toJson()).toList(),
        'archivedCompanyTransactions': archivedCompanyTransactions.map((e) => e.toJson()).toList(),
        'archivedVehicleExpenses': archivedVehicleExpenses.map((e) => e.toJson()).toList(),
        'categories': categories.map((e) => e.toJson()).toList(),
        'budgets': budgets.map((e) => e.toJson()).toList(),
        'employees': employees.map((e) => e.toJson()).toList(),
        'attendance': attendance.map((e) => e.toJson()).toList(),
        'leaveRequests': leaveRequests.map((e) => e.toJson()).toList(),
        'payrollRecords': payrollRecords.map((e) => e.toJson()).toList(),
        'vehicles': vehicles.map((e) => e.toJson()).toList(),
        'vehicleExpenses': vehicleExpenses.map((e) => e.toJson()).toList(),
        'containers': containers.map((e) => e.toJson()).toList(),
        'documents': documents.map((e) => e.toJson()).toList(),
        'personalStatements': personalStatements.map((e) => e.toJson()).toList(),
        'notifications': notifications.map((e) => e.toJson()).toList(),
        'exchangeRates': exchangeRates.map((e) => e.toJson()).toList(),
        'auditLogs': auditLogs.map((e) => e.toJson()).toList(),
        'settings': settings.toJson(),
      };

  String encode() => jsonEncode(toJson());

  factory AppState.fromJson(Map<String, dynamic> json) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) build) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => build(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    }

    return AppState(
      personalTransactions: list('personalTransactions', MoneyTransaction.fromJson),
      companyTransactions: list('companyTransactions', MoneyTransaction.fromJson),
      archivedPersonalTransactions:
          list('archivedPersonalTransactions', MoneyTransaction.fromJson),
      archivedCompanyTransactions:
          list('archivedCompanyTransactions', MoneyTransaction.fromJson),
      archivedVehicleExpenses: list('archivedVehicleExpenses', VehicleExpense.fromJson),
      categories: list('categories', Category.fromJson),
      budgets: list('budgets', Budget.fromJson),
      employees: list('employees', Employee.fromJson),
      attendance: list('attendance', AttendanceRecord.fromJson),
      leaveRequests: list('leaveRequests', LeaveRequest.fromJson),
      payrollRecords: list('payrollRecords', PayrollRecord.fromJson),
      vehicles: list('vehicles', Vehicle.fromJson),
      vehicleExpenses: list('vehicleExpenses', VehicleExpense.fromJson),
      containers: list('containers', ShippingContainer.fromJson),
      documents: list('documents', AppDocument.fromJson),
      personalStatements: list('personalStatements', PersonalStatementRecord.fromJson),
      notifications: list('notifications', AppNotification.fromJson),
      exchangeRates: list('exchangeRates', ExchangeRate.fromJson),
      auditLogs: list('auditLogs', AuditLog.fromJson),
      settings: json['settings'] is Map
          ? AppSettings.fromJson(Map<String, dynamic>.from(json['settings'] as Map))
          : AppSettings(),
    );
  }

  factory AppState.decode(String source) {
    final raw = jsonDecode(source);
    if (raw is! Map) throw const FormatException('Invalid data file: expected an object.');
    return AppState.fromJson(Map<String, dynamic>.from(raw));
  }

  factory AppState.empty() => AppState();

  /// Default categories are configuration, not demo business records. They are
  /// created once on first setup and can be edited or deleted by the owner.
  static List<Category> defaultCategories() {
    final now = DateTime.now();
    final names = <TransactionType, List<String>>{
      TransactionType.expense: [
        'Food',
        'Shopping',
        'Transportation',
        'Rent',
        'Utilities',
        'Travel',
        'Healthcare',
        'Education',
        'Office',
        'Equipment',
        'Maintenance',
        'Other',
      ],
      TransactionType.income: [
        'Salary',
        'Business Income',
        'Client Payment',
        'Investment',
        'Gift',
        'Rental Income',
        'Other',
      ],
    };
    var index = 0;
    return [
      for (final entry in names.entries)
        for (final name in entry.value)
          Category(
            id: 'cat-${entry.key.name}-${index++}',
            name: name,
            type: entry.key,
            createdAt: now,
            updatedAt: now,
          ),
    ];
  }

  /// Currencies without an explicit rate are treated as the base currency.
  /// Non-base currencies require a configured rate before a record is saved.
  List<String> get currencies {
    final values = <String>{settings.baseCurrency, 'USD', 'EUR', 'PKR', 'JPY'};
    for (final rate in exchangeRates) {
      values.add(rate.fromCurrency);
      values.add(rate.toCurrency);
    }
    return values.toList()..sort();
  }
}
