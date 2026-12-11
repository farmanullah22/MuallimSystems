import 'package:flutter/material.dart';

import '../../../data/models/models.dart';
import '../../../data/services/financial_calculator.dart';

/// Reporting periods used by the personal transaction history and reports.
enum PersonalPeriod { thisMonth, lastMonth, thisYear, all }

extension PersonalPeriodX on PersonalPeriod {
  String get label => switch (this) {
        PersonalPeriod.thisMonth => 'This Month',
        PersonalPeriod.lastMonth => 'Last Month',
        PersonalPeriod.thisYear => 'This Year',
        PersonalPeriod.all => 'All',
      };

  /// The range is start-inclusive and end-exclusive so month/year boundaries
  /// never overlap. A null range means "all time".
  DateTimeRange? range(DateTime now) {
    switch (this) {
      case PersonalPeriod.thisMonth:
        return DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 1),
        );
      case PersonalPeriod.lastMonth:
        return DateTimeRange(
          start: DateTime(now.year, now.month - 1, 1),
          end: DateTime(now.year, now.month, 1),
        );
      case PersonalPeriod.thisYear:
        return DateTimeRange(
          start: DateTime(now.year, 1, 1),
          end: DateTime(now.year + 1, 1, 1),
        );
      case PersonalPeriod.all:
        return null;
    }
  }
}

bool withinPeriod(DateTime date, DateTimeRange? range) {
  if (range == null) return true;
  return !date.isBefore(range.start) && date.isBefore(range.end);
}

/// Normalizes every record to the workspace's current base currency.
double normalizedTotal(AppState state, Iterable<MoneyTransaction> transactions) {
  return transactions.fold(
    0.0,
    (sum, tx) => sum + FinancialCalculator.transaction(state, tx),
  );
}

double budgetAmountInBase(AppState state, Budget budget) {
  return FinancialCalculator.budget(state, budget);
}

/// Actual persisted personal spending that falls inside a budget. Company
/// records are intentionally excluded: personal budgets only track personal
/// money.
double budgetSpent(AppState state, Budget budget) {
  final matching = state.personalTransactions.where(
    (tx) =>
        tx.type == TransactionType.expense &&
        budget.isActiveOn(tx.date) &&
        (budget.categoryId != null
            ? tx.categoryId == budget.categoryId
            : tx.category == budget.category),
  );
  return normalizedTotal(state, matching);
}

int categoryUsage(AppState state, Category category) {
  return [...state.personalTransactions, ...state.companyTransactions]
      .where((tx) => tx.categoryId == category.id)
      .length;
}

String monthKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}';

const List<String> _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String shortMonth(DateTime date) => _shortMonths[date.month - 1];

/// Shows a compact label, adding the year when a trend spans multiple years.
String trendLabel(DateTime date, {required bool includeYear}) =>
    includeYear ? '${shortMonth(date)} ${date.year % 100}' : shortMonth(date);
