import { badRequest } from '../lib/errors.js';
import { monthKey, roundMoney, startOfMonth } from '../lib/utils.js';
import { rateBetween } from './currency.js';

function recordBaseAmount(data, record) {
  const storedBase = Number(record.baseAmount ?? record.amount ?? 0);
  const recordCurrency = record.baseCurrency || record.currency || data.settings.baseCurrency;
  const currentBase = data.settings.baseCurrency;

  if (recordCurrency === currentBase) return roundMoney(storedBase);
  const rate = rateBetween(data.exchangeRates, recordCurrency, currentBase, record.date);
  return roundMoney(rate && rate > 0 ? storedBase * rate : storedBase);
}

function transactionTotals(transactions) {
  let income = 0;
  let expense = 0;
  for (const transaction of transactions) {
    if (transaction.type === 'income') income += Number(transaction.baseAmount ?? 0);
    else expense += Number(transaction.baseAmount ?? 0);
  }
  return {
    income: roundMoney(income),
    expense: roundMoney(expense),
    net: roundMoney(income - expense),
    count: transactions.length,
  };
}

function normalizedTransactions(data) {
  return (data.transactions || [])
    .filter((transaction) => !transaction.deletedAt)
    .map((transaction) => ({
      ...transaction,
      baseAmount: recordBaseAmount(data, transaction),
    }));
}

function monthsBack(count) {
  const now = startOfMonth(new Date());
  const months = [];
  for (let index = count - 1; index >= 0; index -= 1) {
    const date = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() - index, 1));
    months.push(date);
  }
  return months;
}

export function buildDashboard(data) {
  const transactions = normalizedTransactions(data);
  const personal = transactions.filter((transaction) => (transaction.scope || 'personal') === 'personal');
  const company = transactions.filter((transaction) => transaction.scope === 'company');

  const payrollPending = (data.payrollRecords || [])
    .filter((record) => record.status !== 'Cancelled')
    .reduce(
      (total, record) =>
        total + Math.max(Number(record.netPayroll || 0) - Number(record.paidAmount || 0), 0),
      0,
    );

  const monthly = monthsBack(6).map((month) => {
    const key = monthKey(month);
    const inMonth = transactions.filter((transaction) => monthKey(transaction.date) === key);
    return { month: key, ...transactionTotals(inMonth) };
  });

  const recent = [...transactions]
    .sort((left, right) => new Date(right.date) - new Date(left.date))
    .slice(0, 8);

  const upcomingArrivals = (data.containers || [])
    .filter((container) => !container.actualArrival)
    .filter((container) => new Date(container.estimatedArrival) >= new Date())
    .sort((left, right) => new Date(left.estimatedArrival) - new Date(right.estimatedArrival))
    .slice(0, 5);

  return {
    generatedAt: new Date().toISOString(),
    baseCurrency: data.settings.baseCurrency,
    totals: {
      personal: transactionTotals(personal),
      company: transactionTotals(company),
      combined: transactionTotals(transactions),
    },
    counts: {
      employees: (data.employees || []).length,
      activeEmployees: (data.employees || []).filter((employee) => employee.status === 'Active').length,
      vehicles: (data.vehicles || []).length,
      vehiclesSold: (data.vehicles || []).filter((vehicle) => vehicle.status === 'Sold').length,
      vehiclesInStock: (data.vehicles || []).filter((vehicle) => vehicle.status !== 'Sold').length,
      containers: (data.containers || []).length,
      containersInTransit: (data.containers || []).filter((container) => !container.actualArrival).length,
      documents: (data.documents || []).length,
      unreadNotifications: (data.notifications || []).filter((notification) => !notification.read).length,
      budgets: (data.budgets || []).length,
    },
    payroll: {
      records: (data.payrollRecords || []).length,
      pendingAmount: roundMoney(payrollPending),
      draftCount: (data.payrollRecords || []).filter((record) => record.status === 'Draft').length,
      approvedCount: (data.payrollRecords || []).filter((record) => record.status === 'Approved').length,
    },
    recentTransactions: recent,
    upcomingArrivals,
    monthly,
  };
}

function parseDate(value, fallback, label) {
  if (!value) return fallback;
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) throw badRequest(`Invalid ${label} date.`);
  return date;
}

export function buildFinancialReport(data, { from, to, scope = 'all', groupBy = 'month' } = {}) {
  const now = new Date();
  const start = parseDate(from, new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() - 11, 1)), 'start');
  const end = parseDate(to, now, 'end');
  if (end < start) throw badRequest('The end date must be on or after the start date.');

  const filtered = normalizedTransactions(data).filter((transaction) => {
    const date = new Date(transaction.date);
    if (date < start || date > end) return false;
    if (scope !== 'all' && (transaction.scope || 'personal') !== scope) return false;
    return true;
  });

  const byCategory = new Map();
  for (const transaction of filtered) {
    const key = transaction.category || 'Uncategorised';
    const current = byCategory.get(key) || { category: key, income: 0, expense: 0, count: 0 };
    if (transaction.type === 'income') current.income += Number(transaction.baseAmount || 0);
    else current.expense += Number(transaction.baseAmount || 0);
    current.count += 1;
    byCategory.set(key, current);
  }

  const byMonthMap = new Map();
  for (const transaction of filtered) {
    const key = monthKey(transaction.date);
    const current = byMonthMap.get(key) || { month: key, income: 0, expense: 0, count: 0 };
    if (transaction.type === 'income') current.income += Number(transaction.baseAmount || 0);
    else current.expense += Number(transaction.baseAmount || 0);
    current.count += 1;
    byMonthMap.set(key, current);
  }

  const byCurrency = new Map();
  for (const transaction of filtered) {
    const key = transaction.currency || data.settings.baseCurrency;
    const current = byCurrency.get(key) || { currency: key, income: 0, expense: 0, count: 0 };
    if (transaction.type === 'income') current.income += Number(transaction.amount || 0);
    else current.expense += Number(transaction.amount || 0);
    current.count += 1;
    byCurrency.set(key, current);
  }

  const totals = transactionTotals(filtered);
  const categoryRows = [...byCategory.values()]
    .map((row) => ({
      ...row,
      income: roundMoney(row.income),
      expense: roundMoney(row.expense),
      net: roundMoney(row.income - row.expense),
    }))
    .sort((left, right) => Math.abs(right.net) - Math.abs(left.net));

  return {
    generatedAt: new Date().toISOString(),
    from: start.toISOString(),
    to: end.toISOString(),
    scope,
    groupBy,
    baseCurrency: data.settings.baseCurrency,
    totals,
    byCategory: categoryRows,
    byMonth: [...byMonthMap.values()]
      .map((row) => ({
        ...row,
        income: roundMoney(row.income),
        expense: roundMoney(row.expense),
      }))
      .sort((left, right) => left.month.localeCompare(right.month)),
    byCurrency: [...byCurrency.values()]
      .map((row) => ({
        ...row,
        income: roundMoney(row.income),
        expense: roundMoney(row.expense),
      }))
      .sort((left, right) => left.currency.localeCompare(right.currency)),
  };
}
