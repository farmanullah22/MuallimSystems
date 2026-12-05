import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static String currency(double amount, {String currency = 'USD', int decimals = 2}) {
    final symbol = switch (currency.toUpperCase()) {
      'USD' => '\$',
      'EUR' => '€',
      'PKR' => 'Rs ',
      'JPY' => '¥',
      'GBP' => '£',
      _ => '$currency ',
    };
    final format = NumberFormat.currency(symbol: symbol, decimalDigits: currency == 'JPY' ? 0 : decimals);
    return format.format(amount);
  }

  static String compactCurrency(double amount, {String currency = 'USD'}) {
    final symbol = switch (currency.toUpperCase()) {
      'USD' => '\$',
      'EUR' => '€',
      'PKR' => 'Rs ',
      'JPY' => '¥',
      _ => '$currency ',
    };
    if (amount.abs() >= 1000000) {
      return '$symbol${(amount / 1000000).toStringAsFixed(1)}M';
    }
    if (amount.abs() >= 1000) {
      return '$symbol${(amount / 1000).toStringAsFixed(1)}K';
    }
    return AppFormatters.currency(amount, currency: currency);
  }

  static String date(DateTime date) => DateFormat('dd MMM yyyy').format(date);
  static String shortDate(DateTime date) => DateFormat('dd MMM').format(date);
  static String monthYear(DateTime date) => DateFormat('MMMM yyyy').format(date);
  static String time(DateTime date) => DateFormat('hh:mm a').format(date);
  static String number(num value) => NumberFormat.decimalPattern().format(value);
}

