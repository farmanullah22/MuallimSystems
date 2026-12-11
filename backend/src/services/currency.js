function latestRate(rates, source, target, asOf) {
  let found = null;
  const moment = new Date(asOf).getTime();

  for (const rate of rates) {
    if (!rate || Number(rate.rate) <= 0) continue;
    if (rate.fromCurrency !== source || rate.toCurrency !== target) continue;
    const effective = new Date(rate.effectiveDate).getTime();
    if (!Number.isFinite(effective) || effective > moment) continue;
    if (!found || effective > new Date(found.effectiveDate).getTime()) found = rate;
  }

  return found;
}

/**
 * Historical currency conversion, matching the Flutter currency service:
 * direct rate, inverse rate, then one-hop cross rates through any currency.
 */
export function rateBetween(rates, from, to, asOf = new Date().toISOString()) {
  const source = String(from || '').toUpperCase();
  const target = String(to || '').toUpperCase();
  if (!source || !target) return null;
  if (source === target) return 1;

  const direct = latestRate(rates, source, target, asOf);
  if (direct) return Number(direct.rate);

  const inverse = latestRate(rates, target, source, asOf);
  if (inverse) return 1 / Number(inverse.rate);

  const hubs = new Set();
  for (const rate of rates) {
    if (rate?.fromCurrency) hubs.add(rate.fromCurrency);
    if (rate?.toCurrency) hubs.add(rate.toCurrency);
  }

  for (const hub of hubs) {
    if (hub === source || hub === target) continue;

    const first = latestRate(rates, source, hub, asOf);
    const second = latestRate(rates, hub, target, asOf);
    if (first && second) return Number(first.rate) * Number(second.rate);

    const firstInverse = latestRate(rates, hub, source, asOf);
    const secondInverse = latestRate(rates, target, hub, asOf);
    if (firstInverse && secondInverse) {
      return (1 / Number(firstInverse.rate)) * (1 / Number(secondInverse.rate));
    }
  }

  return null;
}

export function normalizeCurrency(rates, currency, baseCurrency, date, label) {
  const code = String(currency || baseCurrency).toUpperCase();
  if (code === baseCurrency) {
    return { currency: code, exchangeRate: 1, baseCurrency };
  }

  const rate = rateBetween(rates, code, baseCurrency, date);
  if (!rate || rate <= 0) {
    const error = new Error(
      `No exchange rate is configured for ${code} to ${baseCurrency}. ` +
        'Add one under exchange rates before saving this record.',
    );
    error.status = 400;
    error.code = 'missing_exchange_rate';
    error.label = label;
    throw error;
  }

  return { currency: code, exchangeRate: rate, baseCurrency };
}
