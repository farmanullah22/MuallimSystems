import { badRequest } from '../lib/errors.js';
import { newId, nowIso } from '../lib/utils.js';

const COLLECTION_KEYS = [
  'categories',
  'budgets',
  'employees',
  'attendance',
  'leaveRequests',
  'payrollRecords',
  'vehicles',
  'containers',
  'documents',
  'notifications',
  'exchangeRates',
  'auditLogs',
];

function clone(value) {
  return value === undefined ? undefined : structuredClone(value);
}

/**
 * Converts the backend's canonical collections into the exact snapshot shape
 * used by the Flutter app (`AppState.toJson`).
 */
export function toAppState(data) {
  const active = (data.transactions || []).filter((transaction) => !transaction.deletedAt);
  const byScope = (scope, archived) =>
    active
      .filter((transaction) => (transaction.scope || 'personal') === scope && Boolean(transaction.archived) === archived)
      .map((transaction) => {
        const { scope, archived: _archived, ...rest } = transaction;
        return rest;
      });

  const archivedVehicleExpenses = (data.vehicleExpenses || [])
    .filter((expense) => expense.deletedAt)
    .map((expense) => clone(expense));
  const activeVehicleExpenses = (data.vehicleExpenses || [])
    .filter((expense) => !expense.deletedAt)
    .map((expense) => clone(expense));

  const result = {
    personalTransactions: byScope('personal', false),
    companyTransactions: byScope('company', false),
    archivedPersonalTransactions: byScope('personal', true),
    archivedCompanyTransactions: byScope('company', true),
    archivedVehicleExpenses,
    settings: clone(data.settings),
  };

  for (const key of COLLECTION_KEYS) {
    result[key] = clone(data[key] || []);
  }
  result.vehicleExpenses = activeVehicleExpenses;
  return result;
}

function normalizeCollectionItem(item, index, prefix = 'item') {
  if (!item || typeof item !== 'object' || Array.isArray(item)) return null;
  const now = nowIso();
  return {
    ...item,
    id: String(item.id || newId(`${prefix}-${index}`)),
    createdAt: item.createdAt || item.date || now,
    ...(Object.hasOwn(item, 'updatedAt') ? { updatedAt: item.updatedAt || now } : {}),
  };
}

function readCollection(snapshot, key, prefix) {
  const value = snapshot[key];
  if (value === undefined || value === null) return [];
  if (!Array.isArray(value)) throw badRequest(`"${key}" must be an array.`);
  return value
    .map((item, index) => normalizeCollectionItem(item, index, prefix))
    .filter(Boolean);
}

function mergeTransactions(snapshot, data) {
  const sources = [
    ['personalTransactions', 'personal', false],
    ['companyTransactions', 'company', false],
    ['archivedPersonalTransactions', 'personal', true],
    ['archivedCompanyTransactions', 'company', true],
  ];

  const byId = new Map();
  let generated = 0;

  for (const [key, scope, archived] of sources) {
    const list = Array.isArray(snapshot[key]) ? snapshot[key] : [];
    for (const raw of list) {
      if (!raw || typeof raw !== 'object' || Array.isArray(raw)) continue;
      const item = {
        ...raw,
        id: String(raw.id || newId(`tx-${generated++}`)),
        scope,
        archived,
        deletedAt: raw.deletedAt || null,
        createdAt: raw.createdAt || raw.date || nowIso(),
        updatedAt: raw.updatedAt || raw.createdAt || raw.date || nowIso(),
      };
      byId.set(item.id, item);
    }
  }

  return [...byId.values()];
}

function mergeVehicleExpenses(snapshot) {
  const byId = new Map();
  let generated = 0;

  const add = (list, archived) => {
    if (!Array.isArray(list)) return;
    for (const raw of list) {
      if (!raw || typeof raw !== 'object' || Array.isArray(raw)) continue;
      const item = {
        ...raw,
        id: String(raw.id || newId(`vexp-${generated++}`)),
        deletedAt: archived ? raw.deletedAt || nowIso() : raw.deletedAt || null,
        createdAt: raw.createdAt || raw.date || nowIso(),
        updatedAt: raw.updatedAt || raw.createdAt || raw.date || nowIso(),
      };
      byId.set(item.id, item);
    }
  };

  add(snapshot.vehicleExpenses, false);
  add(snapshot.archivedVehicleExpenses, true);
  return [...byId.values()];
}

/**
 * Replaces all business data (not the owner account) from an AppState-shaped
 * snapshot. Used by state sync and backup restore.
 */
export function applyAppState(snapshot, data) {
  if (!snapshot || typeof snapshot !== 'object' || Array.isArray(snapshot)) {
    throw badRequest('Backup data must be a JSON object containing an app state snapshot.');
  }

  data.transactions = mergeTransactions(snapshot, data);
  data.vehicleExpenses = mergeVehicleExpenses(snapshot);

  const prefixes = {
    categories: 'cat',
    budgets: 'budget',
    employees: 'emp',
    attendance: 'att',
    leaveRequests: 'leave',
    payrollRecords: 'payroll',
    vehicles: 'veh',
    containers: 'cont',
    documents: 'doc',
    notifications: 'notif',
    exchangeRates: 'rate',
    auditLogs: 'audit',
  };

  for (const key of COLLECTION_KEYS) {
    data[key] = readCollection(snapshot, key, prefixes[key]);
  }

  data.settings = {
    ...data.settings,
    ...(snapshot.settings && typeof snapshot.settings === 'object' ? snapshot.settings : {}),
    updatedAt: nowIso(),
  };

  return data;
}

export function createBackup(data) {
  return {
    format: 'muallim-backup',
    version: 1,
    exportedAt: nowIso(),
    appState: toAppState(data),
  };
}
