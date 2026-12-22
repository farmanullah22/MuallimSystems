import fs from 'node:fs/promises';
import path from 'node:path';

import { nowIso } from '../lib/utils.js';

export function defaultSettings(now = nowIso()) {
  return {
    businessName: 'Muallim Group',
    tagline: 'Manage. Grow. Succeed.',
    businessType: 'Business & Trading Management',
    ownerName: '',
    ownerEmail: '',
    ownerPhone: '',
    address: '',
    city: '',
    country: '',
    baseCurrency: 'USD',
    showOriginalCurrency: true,
    payrollReminders: true,
    shipmentUpdates: true,
    expenseAlerts: true,
    weeklyReports: false,
    biometricEnabled: false,
    setupCompleted: false,
    createdAt: now,
    updatedAt: now,
  };
}

export function defaultCategories(now = nowIso()) {
  const groups = {
    expense: [
      'Food',
      'Shopping',
      'Transportation',
      'Rent',
      'Utilities',
      'Travel',
      'Healthcare',
      'Education',
      'Office',
      'Equipment',
      'Maintenance',
      'Other',
    ],
    income: [
      'Salary',
      'Business Income',
      'Client Payment',
      'Investment',
      'Gift',
      'Rental Income',
      'Other',
    ],
  };

  let index = 0;
  const categories = [];
  for (const [type, names] of Object.entries(groups)) {
    for (const name of names) {
      categories.push({
        id: `cat-${type}-${index++}`,
        name,
        type,
        isArchived: false,
        createdAt: now,
        updatedAt: now,
      });
    }
  }
  return categories;
}

export function emptyData(now = nowIso()) {
  return {
    account: null,
    settings: defaultSettings(now),
    transactions: [],
    categories: [],
    budgets: [],
    employees: [],
    attendance: [],
    leaveRequests: [],
    payrollRecords: [],
    vehicles: [],
    vehicleExpenses: [],
    containers: [],
    documents: [],
    notifications: [],
    exchangeRates: [],
    auditLogs: [],
  };
}

/**
 * Single-file atomic JSON store with serialized async mutations.
 * Mutations run against a cloned draft so thrown errors leave stored state intact.
 */
export class JsonStore {
  constructor({ file, seed = emptyData }) {
    this.file = file;
    this.seed = seed;
    this._data = null;
    this._queue = Promise.resolve();
  }

  async init() {
    await fs.mkdir(path.dirname(this.file), { recursive: true });
    try {
      const raw = await fs.readFile(this.file, 'utf8');
      const parsed = JSON.parse(raw);
      const base = this.seed();
      this._data = {
        ...base,
        ...parsed,
        settings: {
          ...base.settings,
          ...(parsed?.settings && typeof parsed.settings === 'object' ? parsed.settings : {}),
        },
      };
    } catch (error) {
      if (error?.code !== 'ENOENT') throw error;
      this._data = this.seed();
      await this._writeAtomic(this._data);
    }
    return this.snapshot();
  }

  snapshot() {
    if (!this._data) {
      throw new Error('JsonStore must be initialized before reading.');
    }
    return structuredClone(this._data);
  }

  async read() {
    await this._queue;
    return this.snapshot();
  }

  mutate(fn) {
    const run = this._queue.then(async () => {
      const draft = this.snapshot();
      const result = await fn(draft);
      await this._writeAtomic(draft);
      this._data = draft;
      return result;
    });
    // Keep the queue alive even if a mutation rejects.
    this._queue = run.catch(() => {});
    return run;
  }

  async _writeAtomic(data) {
    const dir = path.dirname(this.file);
    await fs.mkdir(dir, { recursive: true });
    const tempFile = `${this.file}.${process.pid}.${Date.now()}.tmp`;
    await fs.writeFile(tempFile, `${JSON.stringify(data, null, 2)}\n`, 'utf8');
    await fs.rename(tempFile, this.file);
  }
}
