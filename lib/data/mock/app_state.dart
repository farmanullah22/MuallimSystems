import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';

class AppState {
  AppState({
    required this.personalTransactions,
    required this.companyTransactions,
    required this.employees,
    required this.payrollRecords,
    required this.vehicles,
    required this.vehicleExpenses,
    required this.containers,
    required this.documents,
    required this.notifications,
  });

  final List<MoneyTransaction> personalTransactions;
  final List<MoneyTransaction> companyTransactions;
  final List<Employee> employees;
  final List<PayrollRecord> payrollRecords;
  final List<Vehicle> vehicles;
  final List<VehicleExpense> vehicleExpenses;
  final List<ShippingContainer> containers;
  final List<AppDocument> documents;
  final List<AppNotification> notifications;

  AppState copyWith({
    List<MoneyTransaction>? personalTransactions,
    List<MoneyTransaction>? companyTransactions,
    List<Employee>? employees,
    List<PayrollRecord>? payrollRecords,
    List<Vehicle>? vehicles,
    List<VehicleExpense>? vehicleExpenses,
    List<ShippingContainer>? containers,
    List<AppDocument>? documents,
    List<AppNotification>? notifications,
  }) {
    return AppState(
      personalTransactions: personalTransactions ?? this.personalTransactions,
      companyTransactions: companyTransactions ?? this.companyTransactions,
      employees: employees ?? this.employees,
      payrollRecords: payrollRecords ?? this.payrollRecords,
      vehicles: vehicles ?? this.vehicles,
      vehicleExpenses: vehicleExpenses ?? this.vehicleExpenses,
      containers: containers ?? this.containers,
      documents: documents ?? this.documents,
      notifications: notifications ?? this.notifications,
    );
  }
}

class AppNotification {
  AppNotification({required this.id, required this.title, required this.message, required this.date, this.read = false});
  final String id;
  final String title;
  final String message;
  final DateTime date;
  final bool read;
}

class AppStateNotifier extends StateNotifier<AppState> {
  AppStateNotifier() : super(_seed());

  static AppState _seed() {
    final now = DateTime.now();
    final employees = [
      Employee(id: 'e1', employeeId: 'MS-001', name: 'Ahmed Hassan', designation: 'Operations Manager', department: 'Operations', email: 'ahmed@muallimgroup.com', phone: '+92 300 1234567', address: 'Lahore, Pakistan', joiningDate: DateTime(2023, 3, 12), baseSalary: 1800, allowances: 250, deductions: 120, paymentMethod: 'Bank Transfer', status: 'Active', bankDetails: 'HBL **** 4821'),
      Employee(id: 'e2', employeeId: 'MS-002', name: 'Sara Khan', designation: 'Accountant', department: 'Finance', email: 'sara@muallimgroup.com', phone: '+92 321 5550199', address: 'Islamabad, Pakistan', joiningDate: DateTime(2023, 8, 1), baseSalary: 1500, allowances: 200, deductions: 90, paymentMethod: 'Bank Transfer', status: 'Active', bankDetails: 'UBL **** 1102'),
      Employee(id: 'e3', employeeId: 'MS-003', name: 'Bilal Raza', designation: 'Logistics Coordinator', department: 'Trading', email: 'bilal@muallimgroup.com', phone: '+92 333 7778899', address: 'Karachi, Pakistan', joiningDate: DateTime(2024, 1, 15), baseSalary: 1300, allowances: 150, deductions: 70, paymentMethod: 'Cash', status: 'Active'),
      Employee(id: 'e4', employeeId: 'MS-004', name: 'Fatima Noor', designation: 'HR Officer', department: 'HR', email: 'fatima@muallimgroup.com', phone: '+92 345 2223344', address: 'Lahore, Pakistan', joiningDate: DateTime(2024, 6, 10), baseSalary: 1200, allowances: 120, deductions: 60, paymentMethod: 'Bank Transfer', status: 'On Leave', bankDetails: 'MCB **** 9001'),
    ];

    final vehicles = [
      Vehicle(id: 'v1', make: 'Toyota', model: 'Land Cruiser', year: 2021, chassisNumber: 'JTMHV05J504123456', purchasePrice: 28500, currency: 'USD', auctionFees: 850, japanTransport: 450, exportFees: 300, shippingCost: 1200, customs: 3200, clearance: 650, irelandTransport: 280, otherCosts: 200, status: 'In Transit', containerNumber: 'MSKU-7845123', purchaseDate: DateTime(2026, 9, 12), imageUrl: 'https://images.unsplash.com/photo-1519641471654-76ce0107ad1b?w=1200'),
      Vehicle(id: 'v2', make: 'Honda', model: 'Civic Type R', year: 2022, chassisNumber: 'JHMFK8G69N0123456', purchasePrice: 24000, currency: 'USD', auctionFees: 700, japanTransport: 400, exportFees: 280, shippingCost: 1100, customs: 2800, clearance: 600, irelandTransport: 250, otherCosts: 150, status: 'Arrived in Ireland', containerNumber: 'MSKU-7845123', purchaseDate: DateTime(2026, 8, 5), imageUrl: 'https://images.unsplash.com/photo-1606664515524-ed2f786a0bd6?w=1200'),
      Vehicle(id: 'v3', make: 'Nissan', model: 'Skyline GT-R', year: 2020, chassisNumber: 'BNR34-401234', purchasePrice: 42000, currency: 'USD', auctionFees: 1200, japanTransport: 500, exportFees: 350, shippingCost: 1400, customs: 4500, clearance: 800, irelandTransport: 350, otherCosts: 300, status: 'Sold', containerNumber: 'TCLU-9912345', purchaseDate: DateTime(2026, 5, 20), sellingPrice: 59500, imageUrl: 'https://images.unsplash.com/photo-1542362567-b07e54358753?w=1200'),
      Vehicle(id: 'v4', make: 'Toyota', model: 'Prius', year: 2023, chassisNumber: 'JTDKN3DU5P0123456', purchasePrice: 14500, currency: 'USD', auctionFees: 550, japanTransport: 350, exportFees: 250, shippingCost: 1000, customs: 1900, clearance: 500, irelandTransport: 220, otherCosts: 120, status: 'Japan Port', containerNumber: 'HLBU-2200456', purchaseDate: DateTime(2026, 10, 2), imageUrl: 'https://images.unsplash.com/photo-1619767886558-efdc259cde1a?w=1200'),
    ];

    final containers = [
      ShippingContainer(id: 'c1', containerNumber: 'MSKU-7845123', shippingCompany: 'Maersk Line', departurePort: 'Yokohama, Japan', destinationPort: 'Dublin, Ireland', departureDate: DateTime(2026, 10, 10), estimatedArrival: DateTime(2026, 11, 20), containerCost: 4200, currency: 'USD', status: 'In Transit', vehicleIds: ['v1', 'v2']),
      ShippingContainer(id: 'c2', containerNumber: 'TCLU-9912345', shippingCompany: 'ONE', departurePort: 'Osaka, Japan', destinationPort: 'Cork, Ireland', departureDate: DateTime(2026, 6, 1), estimatedArrival: DateTime(2026, 7, 10), actualArrival: DateTime(2026, 7, 12), containerCost: 3900, currency: 'USD', status: 'Delivered', vehicleIds: ['v3']),
      ShippingContainer(id: 'c3', containerNumber: 'HLBU-2200456', shippingCompany: 'Hapag-Lloyd', departurePort: 'Nagoya, Japan', destinationPort: 'Dublin, Ireland', departureDate: DateTime(2026, 11, 5), estimatedArrival: DateTime(2026, 12, 15), containerCost: 4100, currency: 'USD', status: 'At Japan Port', vehicleIds: ['v4']),
    ];

    final personal = [
      MoneyTransaction(id: 'p1', title: 'Monthly Salary', category: 'Salary', amount: 5200, currency: 'USD', date: now.subtract(const Duration(days: 2)), paymentMethod: 'Bank Transfer', type: TransactionType.income, description: 'Owner monthly draw'),
      MoneyTransaction(id: 'p2', title: 'Grocery Shopping', category: 'Food', amount: 185.50, currency: 'USD', date: now.subtract(const Duration(days: 1)), paymentMethod: 'Credit/Debit Card', type: TransactionType.expense, description: 'Weekly groceries'),
      MoneyTransaction(id: 'p3', title: 'Electricity Bill', category: 'Utilities', amount: 240, currency: 'USD', date: now.subtract(const Duration(days: 5)), paymentMethod: 'Bank Transfer', type: TransactionType.expense),
      MoneyTransaction(id: 'p4', title: 'Flight Tickets', category: 'Travel', amount: 860, currency: 'USD', date: now.subtract(const Duration(days: 10)), paymentMethod: 'Credit/Debit Card', type: TransactionType.expense),
      MoneyTransaction(id: 'p5', title: 'Freelance Consulting', category: 'Business Income', amount: 1200, currency: 'USD', date: now.subtract(const Duration(days: 12)), paymentMethod: 'Bank Transfer', type: TransactionType.income),
      MoneyTransaction(id: 'p6', title: 'Car Fuel', category: 'Transportation', amount: 95, currency: 'USD', date: now.subtract(const Duration(days: 3)), paymentMethod: 'Cash', type: TransactionType.expense),
    ];

    final company = [
      MoneyTransaction(id: 'cT1', title: 'Client Payment - Project Alpha', category: 'Client Payment', amount: 12500, currency: 'USD', date: now.subtract(const Duration(days: 4)), paymentMethod: 'Bank Transfer', type: TransactionType.income),
      MoneyTransaction(id: 'cT2', title: 'Office Rent', category: 'Office', amount: 2200, currency: 'USD', date: now.subtract(const Duration(days: 6)), paymentMethod: 'Bank Transfer', type: TransactionType.expense),
      MoneyTransaction(id: 'cT3', title: 'Office Utilities', category: 'Utilities', amount: 480, currency: 'USD', date: now.subtract(const Duration(days: 8)), paymentMethod: 'Bank Transfer', type: TransactionType.expense),
      MoneyTransaction(id: 'cT4', title: 'Equipment Purchase', category: 'Equipment', amount: 1650, currency: 'USD', date: now.subtract(const Duration(days: 14)), paymentMethod: 'Credit/Debit Card', type: TransactionType.expense),
    ];

    return AppState(
      personalTransactions: personal,
      companyTransactions: company,
      employees: employees,
      payrollRecords: [
        PayrollRecord(id: 'pr1', period: 'October 2026', totalEmployees: 4, grossSalary: 6320, totalDeductions: 340, netPayroll: 5980, paidAmount: 5980, status: 'Paid', date: DateTime(2026, 10, 31)),
        PayrollRecord(id: 'pr2', period: 'September 2026', totalEmployees: 4, grossSalary: 6320, totalDeductions: 340, netPayroll: 5980, paidAmount: 5980, status: 'Paid', date: DateTime(2026, 9, 30)),
        PayrollRecord(id: 'pr3', period: 'November 2026', totalEmployees: 4, grossSalary: 6320, totalDeductions: 340, netPayroll: 5980, paidAmount: 3200, status: 'Pending', date: DateTime(2026, 11, 30)),
      ],
      vehicles: vehicles,
      vehicleExpenses: [
        VehicleExpense(id: 've1', vehicleId: 'v1', category: 'Purchase Price', description: 'Auction purchase', amount: 28500, currency: 'USD', date: DateTime(2026, 9, 12), paymentMethod: 'Bank Transfer'),
        VehicleExpense(id: 've2', vehicleId: 'v1', category: 'Shipping Cost', description: 'Container shipping share', amount: 1200, currency: 'USD', date: DateTime(2026, 10, 10), paymentMethod: 'Bank Transfer'),
        VehicleExpense(id: 've3', vehicleId: 'v1', category: 'Customs', description: 'Estimated customs duty', amount: 3200, currency: 'USD', date: DateTime(2026, 11, 21), paymentMethod: 'Other'),
        VehicleExpense(id: 've4', vehicleId: 'v2', category: 'Purchase Price', description: 'Auction purchase', amount: 24000, currency: 'USD', date: DateTime(2026, 8, 5), paymentMethod: 'Bank Transfer'),
      ],
      containers: containers,
      documents: [
        AppDocument(id: 'd1', name: 'October Payroll.pdf', type: 'PDF', category: 'Payroll Documents', date: DateTime(2026, 10, 31), size: '1.2 MB'),
        AppDocument(id: 'd2', name: 'Employee Handbook.pdf', type: 'PDF', category: 'Company Documents', date: DateTime(2026, 6, 15), size: '3.8 MB'),
        AppDocument(id: 'd3', name: 'Container MSKU-7845123 Invoice.pdf', type: 'PDF', category: 'Company Documents', date: DateTime(2026, 10, 10), size: '860 KB'),
      ],
      notifications: [
        AppNotification(id: 'n1', title: 'Payroll Pending', message: 'November 2026 payroll has pending payments.', date: now.subtract(const Duration(hours: 2))),
        AppNotification(id: 'n2', title: 'Container Update', message: 'MSKU-7845123 is currently in transit to Dublin.', date: now.subtract(const Duration(days: 1))),
        AppNotification(id: 'n3', title: 'New Vehicle Added', message: 'Toyota Prius 2023 was added to inventory.', date: now.subtract(const Duration(days: 3)), read: true),
      ],
    );
  }

  void addPersonalTransaction(MoneyTransaction tx) => state = state.copyWith(personalTransactions: [tx, ...state.personalTransactions]);
  void updatePersonalTransaction(MoneyTransaction tx) => state = state.copyWith(personalTransactions: state.personalTransactions.map((e) => e.id == tx.id ? tx : e).toList());
  void deletePersonalTransaction(String id) => state = state.copyWith(personalTransactions: state.personalTransactions.where((e) => e.id != id).toList());

  void addCompanyTransaction(MoneyTransaction tx) => state = state.copyWith(companyTransactions: [tx, ...state.companyTransactions]);
  void deleteCompanyTransaction(String id) => state = state.copyWith(companyTransactions: state.companyTransactions.where((e) => e.id != id).toList());

  void addEmployee(Employee e) => state = state.copyWith(employees: [e, ...state.employees]);
  void updateEmployee(Employee e) => state = state.copyWith(employees: state.employees.map((x) => x.id == e.id ? e : x).toList());
  void deleteEmployee(String id) => state = state.copyWith(employees: state.employees.where((e) => e.id != id).toList());

  void addVehicle(Vehicle v) => state = state.copyWith(vehicles: [v, ...state.vehicles]);
  void updateVehicle(Vehicle v) => state = state.copyWith(vehicles: state.vehicles.map((x) => x.id == v.id ? v : x).toList());
  void deleteVehicle(String id) => state = state.copyWith(vehicles: state.vehicles.where((e) => e.id != id).toList(), vehicleExpenses: state.vehicleExpenses.where((e) => e.vehicleId != id).toList());

  void addVehicleExpense(VehicleExpense e) => state = state.copyWith(vehicleExpenses: [e, ...state.vehicleExpenses]);
  void deleteVehicleExpense(String id) => state = state.copyWith(vehicleExpenses: state.vehicleExpenses.where((e) => e.id != id).toList());

  void addContainer(ShippingContainer c) => state = state.copyWith(containers: [c, ...state.containers]);
  void updateContainer(ShippingContainer c) => state = state.copyWith(containers: state.containers.map((x) => x.id == c.id ? c : x).toList());
  void deleteContainer(String id) => state = state.copyWith(containers: state.containers.where((e) => e.id != id).toList());

  void addDocument(AppDocument d) => state = state.copyWith(documents: [d, ...state.documents]);
  void deleteDocument(String id) => state = state.copyWith(documents: state.documents.where((e) => e.id != id).toList());

  void markAllNotificationsRead() => state = state.copyWith(notifications: state.notifications.map((n) => AppNotification(id: n.id, title: n.title, message: n.message, date: n.date, read: true)).toList());
}

final appStateProvider = StateNotifierProvider<AppStateNotifier, AppState>((ref) => AppStateNotifier());
