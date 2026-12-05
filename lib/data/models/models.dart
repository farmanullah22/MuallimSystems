enum TransactionType { income, expense }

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
    this.description = '',
    this.attachment,
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final String currency;
  final DateTime date;
  final String paymentMethod;
  final TransactionType type;
  final String description;
  final String? attachment;

  MoneyTransaction copyWith({
    String? title,
    String? category,
    double? amount,
    String? currency,
    DateTime? date,
    String? paymentMethod,
    TransactionType? type,
    String? description,
    String? attachment,
  }) {
    return MoneyTransaction(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      date: date ?? this.date,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      type: type ?? this.type,
      description: description ?? this.description,
      attachment: attachment ?? this.attachment,
    );
  }
}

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
  });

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

  double get netSalary => baseSalary + allowances - deductions;

  Employee copyWith({
    String? name,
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
  }) {
    return Employee(
      id: id,
      employeeId: employeeId,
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
    );
  }
}

class PayrollRecord {
  PayrollRecord({
    required this.id,
    required this.period,
    required this.totalEmployees,
    required this.grossSalary,
    required this.totalDeductions,
    required this.netPayroll,
    required this.paidAmount,
    required this.status,
    required this.date,
  });
  final String id;
  final String period;
  final int totalEmployees;
  final double grossSalary;
  final double totalDeductions;
  final double netPayroll;
  final double paidAmount;
  final String status;
  final DateTime date;
  double get pendingAmount => netPayroll - paidAmount;
}

class PayrollExtractionRow {
  PayrollExtractionRow({
    required this.employeeName,
    required this.employeeId,
    required this.baseSalary,
    required this.allowances,
    required this.deductions,
    required this.matched,
    this.uncertain = false,
  });
  final String employeeName;
  final String employeeId;
  double baseSalary;
  double allowances;
  double deductions;
  bool matched;
  bool uncertain;
  double get netSalary => baseSalary + allowances - deductions;
}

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
    this.imageUrl,
    this.notes = '',
  });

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
  final String? imageUrl;
  final String notes;

  double get totalCost => purchasePrice + auctionFees + japanTransport + exportFees + shippingCost + customs + clearance + irelandTransport + otherCosts;
  double? get profit => sellingPrice == null ? null : sellingPrice! - totalCost;
  bool get isSold => status.toLowerCase() == 'sold' && sellingPrice != null;
  String get title => '$make $model $year';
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
  });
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
  });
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
}

class AppDocument {
  AppDocument({
    required this.id,
    required this.name,
    required this.type,
    required this.category,
    required this.date,
    required this.size,
  });
  final String id;
  final String name;
  final String type;
  final String category;
  final DateTime date;
  final String size;
}

