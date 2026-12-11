import '../models/models.dart';
import 'currency_service.dart';

/// Converts persisted financial records into the workspace's current base
/// currency. Records store the base currency and rate that were effective when
/// they were entered, so changing the base later never rewrites history.
class FinancialCalculator {
  FinancialCalculator._();

  static double? _toCurrentBase({
    required List<ExchangeRate> rates,
    required double amount,
    required String from,
    required String to,
    required DateTime asOf,
  }) {
    try {
      return CurrencyService.toCurrentBase(
        rates: rates,
        baseAmount: amount,
        recordBaseCurrency: from,
        currentBaseCurrency: to,
        asOf: asOf,
      );
    } catch (_) {
      return null;
    }
  }

  static double _sum(Iterable<double?> values) =>
      values.whereType<double>().fold(0.0, (sum, value) => sum + value);

  /// Converts an amount captured in a record's historical base currency to the
  /// workspace's current base currency.
  static double amount(
    AppState state, {
    required double value,
    required String from,
    required DateTime asOf,
  }) {
    return _toCurrentBase(
          rates: state.exchangeRates,
          amount: value,
          from: from,
          to: state.settings.baseCurrency,
          asOf: asOf,
        ) ??
        0;
  }

  static double transaction(AppState state, MoneyTransaction tx) {
    return _toCurrentBase(
          rates: state.exchangeRates,
          amount: tx.baseAmount,
          from: tx.baseCurrency,
          to: state.settings.baseCurrency,
          asOf: tx.date,
        ) ??
        0;
  }

  static double income(AppState state, {bool company = false}) {
    final list = company ? state.companyTransactions : state.personalTransactions;
    return _sum(list.where((t) => t.type == TransactionType.income).map((t) => transaction(state, t)));
  }

  static double expense(AppState state, {bool company = false}) {
    final list = company ? state.companyTransactions : state.personalTransactions;
    return _sum(list.where((t) => t.type == TransactionType.expense).map((t) => transaction(state, t)));
  }

  static double vehicleCost(AppState state, Vehicle vehicle) {
    return _toCurrentBase(
          rates: state.exchangeRates,
          amount: vehicle.baseTotalCost,
          from: vehicle.baseCurrency,
          to: state.settings.baseCurrency,
          asOf: vehicle.purchaseDate,
        ) ??
        0;
  }

  static double vehicleSale(AppState state, Vehicle vehicle) {
    if (vehicle.sellingPrice == null) return 0;
    final saleInRecordBase = vehicle.sellingPrice! * vehicle.exchangeRate;
    return _toCurrentBase(
          rates: state.exchangeRates,
          amount: saleInRecordBase,
          from: vehicle.baseCurrency,
          to: state.settings.baseCurrency,
          asOf: vehicle.sellingDate ?? vehicle.purchaseDate,
        ) ??
        0;
  }

  static double vehicleProfit(AppState state, Vehicle vehicle) {
    if (!vehicle.isSold) return 0;
    return vehicleSale(state, vehicle) - vehicleCost(state, vehicle);
  }

  static double vehicleExpense(AppState state, VehicleExpense expense) {
    return _toCurrentBase(
          rates: state.exchangeRates,
          amount: expense.baseAmount,
          from: expense.baseCurrency,
          to: state.settings.baseCurrency,
          asOf: expense.date,
        ) ??
        0;
  }

  static double containerCost(AppState state, ShippingContainer container) {
    final inRecordBase = container.containerCost * container.exchangeRate;
    return _toCurrentBase(
          rates: state.exchangeRates,
          amount: inRecordBase,
          from: container.baseCurrency,
          to: state.settings.baseCurrency,
          asOf: container.departureDate,
        ) ??
        0;
  }

  static double payroll(AppState state, PayrollRecord record) {
    return _toCurrentBase(
          rates: state.exchangeRates,
          amount: record.netPayroll * record.exchangeRate,
          from: record.baseCurrency,
          to: state.settings.baseCurrency,
          asOf: record.date,
        ) ??
        0;
  }

  static double budget(AppState state, Budget budget) {
    return _toCurrentBase(
          rates: state.exchangeRates,
          amount: budget.amount,
          from: budget.currency,
          to: state.settings.baseCurrency,
          asOf: budget.startDate,
        ) ??
        0;
  }

  /// Number of persisted money records that cannot be expressed in the current
  /// base currency because a required exchange-rate pair is missing.
  static int missingRateCount(AppState state) {
    var count = 0;
    bool missing(String from, DateTime date) {
      if (from == state.settings.baseCurrency) return false;
      return CurrencyService.rateBetween(
            state.exchangeRates,
            from,
            state.settings.baseCurrency,
            asOf: date,
          ) ==
          null;
    }

    for (final tx in state.allTransactions) {
      if (missing(tx.baseCurrency, tx.date)) count++;
    }
    for (final v in state.vehicles) {
      if (missing(v.baseCurrency, v.purchaseDate)) count++;
    }
    for (final e in state.vehicleExpenses) {
      if (missing(e.baseCurrency, e.date)) count++;
    }
    for (final r in state.payrollRecords) {
      if (missing(r.baseCurrency, r.date)) count++;
    }
    for (final c in state.containers) {
      if (missing(c.baseCurrency, c.departureDate)) count++;
    }
    for (final b in state.budgets) {
      if (missing(b.currency, b.startDate)) count++;
    }
    return count;
  }
}
