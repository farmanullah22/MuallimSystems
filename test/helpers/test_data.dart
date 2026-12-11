import 'dart:typed_data';

import 'package:muallim_group/data/local/local_database.dart';
import 'package:muallim_group/data/mock/app_state.dart';
import 'package:muallim_group/data/models/models.dart';
import 'package:muallim_group/data/repositories/app_repository.dart';

/// Shared in-memory persistence harness for unit tests.
class TestHarness {
  TestHarness._(this.database, this.repository, this.notifier, this.state);

  final LocalDatabase database;
  final AppRepository repository;
  final AppStateNotifier notifier;
  final AppState state;

  AppState get current => notifier.state;

  static Future<TestHarness> create({
    AppState? initial,
    bool withCategories = true,
    String baseCurrency = 'USD',
  }) async {
    final database = await LocalDatabase.openMemory(
      name: 'test-${DateTime.now().microsecondsSinceEpoch}',
    );
    final repository = AppRepository(database);
    final seed = initial ??
        AppState(
          settings: AppSettings(baseCurrency: baseCurrency),
          categories: withCategories ? AppState.defaultCategories() : const [],
        );
    final notifier = AppStateNotifier(
      repository: repository,
      initialState: seed,
    );
    return TestHarness._(database, repository, notifier, seed);
  }

  Future<void> dispose() => database.close();
}

MoneyTransaction transaction({
  String id = 'tx-1',
  String title = 'Test transaction',
  String category = 'Food',
  String? categoryId,
  double amount = 100,
  String currency = 'USD',
  TransactionType type = TransactionType.expense,
  DateTime? date,
  double exchangeRate = 1,
  String baseCurrency = 'USD',
  double? baseAmount,
}) {
  return MoneyTransaction(
    id: id,
    title: title,
    category: category,
    categoryId: categoryId,
    amount: amount,
    currency: currency,
    date: date ?? DateTime(2026, 1, 15),
    paymentMethod: 'Cash',
    type: type,
    exchangeRate: exchangeRate,
    baseCurrency: baseCurrency,
    baseAmount: baseAmount,
  );
}

Employee employee({
  String id = 'emp-1',
  String employeeId = 'EMP-001',
  String name = 'Ayesha Khan',
  double baseSalary = 5000,
  double allowances = 500,
  double deductions = 200,
  String status = 'Active',
}) {
  return Employee(
    id: id,
    employeeId: employeeId,
    name: name,
    designation: 'Operations Manager',
    department: 'Operations',
    email: 'ayesha@example.com',
    phone: '+9200000000',
    address: 'Lahore',
    joiningDate: DateTime(2025, 1, 1),
    baseSalary: baseSalary,
    allowances: allowances,
    deductions: deductions,
    paymentMethod: 'Bank Transfer',
    status: status,
  );
}

Vehicle vehicle({
  String id = 'veh-1',
  String chassisNumber = 'CHASSIS-001',
  double purchasePrice = 10000,
  String currency = 'USD',
  String containerNumber = '',
  String status = 'Purchased',
  DateTime? purchaseDate,
}) {
  return Vehicle(
    id: id,
    make: 'Toyota',
    model: 'Prius',
    year: 2022,
    chassisNumber: chassisNumber,
    purchasePrice: purchasePrice,
    currency: currency,
    auctionFees: 100,
    japanTransport: 200,
    exportFees: 50,
    shippingCost: 300,
    customs: 150,
    clearance: 80,
    irelandTransport: 120,
    otherCosts: 20,
    status: status,
    containerNumber: containerNumber,
    purchaseDate: purchaseDate ?? DateTime(2026, 1, 1),
  );
}

ShippingContainer container({
  String id = 'con-1',
  String containerNumber = 'CONT-001',
  List<String> vehicleIds = const [],
  String currency = 'USD',
  double cost = 1200,
}) {
  return ShippingContainer(
    id: id,
    containerNumber: containerNumber,
    shippingCompany: 'Oceanic',
    departurePort: 'Yokohama',
    destinationPort: 'Dublin',
    departureDate: DateTime(2026, 1, 5),
    estimatedArrival: DateTime(2026, 2, 20),
    containerCost: cost,
    currency: currency,
    status: 'At Japan Port',
    vehicleIds: vehicleIds,
  );
}

ExchangeRate rate({
  String id = 'rate-1',
  String from = 'EUR',
  String to = 'USD',
  double value = 1.1,
  DateTime? effectiveDate,
}) {
  return ExchangeRate(
    id: id,
    fromCurrency: from,
    toCurrency: to,
    rate: value,
    effectiveDate: effectiveDate ?? DateTime(2026, 1, 1),
  );
}

Uint8List textBytes(String value) => Uint8List.fromList(value.codeUnits);
