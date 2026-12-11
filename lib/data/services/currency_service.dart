import '../models/models.dart';

/// Currency conversion with historical, effective-dated rates.
///
/// A rate is looked up as of the record date, so entering a newer rate later
/// never changes how an old record is displayed. Cross-rates are resolved via
/// the configured base currency.
class CurrencyService {
  CurrencyService._();

  static double? rateBetween(
    List<ExchangeRate> rates,
    String from,
    String to, {
    DateTime? asOf,
  }) {
    if (from == to) return 1;
    final date = asOf ?? DateTime.now();

    ExchangeRate? latest(String source, String target) {
      ExchangeRate? found;
      for (final rate in rates) {
        if (rate.rate <= 0) continue;
        if (rate.fromCurrency != source || rate.toCurrency != target) continue;
        if (rate.effectiveDate.isAfter(date)) continue;
        if (found == null || rate.effectiveDate.isAfter(found.effectiveDate)) {
          found = rate;
        }
      }
      return found;
    }

    final direct = latest(from, to);
    if (direct != null) return direct.rate;

    final inverse = latest(to, from);
    if (inverse != null && inverse.rate > 0) return 1 / inverse.rate;

    // Try through every currency that has both legs configured.
    final hubs = <String>{
      for (final r in rates) ...[r.fromCurrency, r.toCurrency],
    };
    for (final hub in hubs) {
      if (hub == from || hub == to) continue;
      final first = latest(from, hub);
      final second = latest(hub, to);
      if (first != null && second != null) return first.rate * second.rate;
      final firstInv = latest(hub, from);
      final secondInv = latest(to, hub);
      if (firstInv != null && secondInv != null && firstInv.rate > 0 && secondInv.rate > 0) {
        return (1 / firstInv.rate) * (1 / secondInv.rate);
      }
    }
    return null;
  }

  static double convert(
    List<ExchangeRate> rates,
    double amount,
    String from,
    String to, {
    DateTime? asOf,
  }) {
    final rate = rateBetween(rates, from, to, asOf: asOf);
    if (rate == null) {
      throw StateError('No exchange rate is configured for $from to $to.');
    }
    return amount * rate;
  }

  /// Converts a previously normalized amount into the current base currency.
  /// When the configured base changes, old records are re-expressed using the
  /// same effective date, never by adding mixed currencies together.
  static double toCurrentBase({
    required List<ExchangeRate> rates,
    required double baseAmount,
    required String recordBaseCurrency,
    required String currentBaseCurrency,
    DateTime? asOf,
  }) {
    if (recordBaseCurrency == currentBaseCurrency) return baseAmount;
    return convert(rates, baseAmount, recordBaseCurrency, currentBaseCurrency, asOf: asOf);
  }
}
