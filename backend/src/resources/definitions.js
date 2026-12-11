import { z } from 'zod';

import { badRequest, conflict, notFound } from '../lib/errors.js';
import {
  booleanField,
  dateField,
  moneyFields,
  nonNegativeNumberField,
  nullableDateField,
  nullableTextField,
  numberField,
  optionalBooleanField,
  optionalDateField,
  optionalTextField,
  positiveNumberField,
  stringListField,
  textField,
} from '../lib/schemas.js';
import { newId, nowIso, roundMoney, sameDay } from '../lib/utils.js';
import { normalizeCurrency } from '../services/currency.js';

const scopeField = z.enum(['personal', 'company']);
const transactionTypeField = z.enum(['income', 'expense']);
const attendanceStatusField = z.enum(['present', 'absent', 'late', 'halfDay', 'leave']);
const leaveStatusField = z.enum(['pending', 'approved', 'rejected']);
const payrollStatusField = z.enum(['Draft', 'Approved', 'Paid', 'Partially Paid', 'Cancelled']);

const payrollItemSchema = z.object({
  id: z.string().trim().optional(),
  employeeId: textField.min(1),
  employeeCode: optionalTextField,
  employeeName: textField.min(1),
  baseSalary: nonNegativeNumberField,
  allowances: nonNegativeNumberField.optional(),
  bonuses: nonNegativeNumberField.optional(),
  overtime: nonNegativeNumberField.optional(),
  deductions: nonNegativeNumberField.optional(),
  advances: nonNegativeNumberField.optional(),
  otherAdjustments: numberField.optional(),
  netSalary: numberField.optional(),
  paidAmount: nonNegativeNumberField.optional(),
  notes: optionalTextField,
});

function requiredText(label) {
  return textField.min(1, `${label} is required.`);
}

function optionalPositiveNumber() {
  return z.coerce.number().finite().positive().nullable().optional();
}

function normalizeTransaction(record, data) {
  const settings = data.settings;
  const date = record.date || nowIso();
  const amount = Number(record.amount);
  if (!(amount > 0)) throw badRequest('Amount must be greater than zero.');

  const currency = normalizeCurrency(
    data.exchangeRates,
    record.currency || settings.baseCurrency,
    settings.baseCurrency,
    date,
    'transaction',
  );

  return {
    ...record,
    title: String(record.title || '').trim(),
    category: String(record.category || '').trim(),
    amount,
    date,
    scope: record.scope || 'personal',
    type: record.type || 'expense',
    paymentMethod: record.paymentMethod || 'Cash',
    description: record.description || '',
    currency: currency.currency,
    exchangeRate: currency.exchangeRate,
    baseCurrency: currency.baseCurrency,
    baseAmount: roundMoney(amount * currency.exchangeRate),
    archived: Boolean(record.archived),
    deletedAt: record.deletedAt || null,
  };
}

function normalizeVehicle(record, data) {
  const settings = data.settings;
  const purchaseDate = record.purchaseDate || nowIso();
  const costFields = [
    'purchasePrice',
    'auctionFees',
    'japanTransport',
    'exportFees',
    'shippingCost',
    'customs',
    'clearance',
    'irelandTransport',
    'otherCosts',
  ];

  const costs = Object.fromEntries(
    costFields.map((field) => [field, Number(record[field] ?? 0)]),
  );
  for (const [field, value] of Object.entries(costs)) {
    if (!Number.isFinite(value) || value < 0) {
      throw badRequest(`${field} cannot be negative.`);
    }
  }

  const sellingPrice = record.sellingPrice === null || record.sellingPrice === undefined
    ? null
    : Number(record.sellingPrice);
  if (sellingPrice !== null && !(sellingPrice > 0)) {
    throw badRequest('Selling price must be greater than zero.');
  }

  const currency = normalizeCurrency(
    data.exchangeRates,
    record.currency || settings.baseCurrency,
    settings.baseCurrency,
    purchaseDate,
    'vehicle',
  );

  const totalCost = Object.values(costs).reduce((sum, value) => sum + value, 0);

  return {
    ...record,
    ...costs,
    purchaseDate,
    sellingPrice,
    currency: currency.currency,
    exchangeRate: currency.exchangeRate,
    baseCurrency: currency.baseCurrency,
    baseTotalCost: roundMoney(totalCost * currency.exchangeRate),
    status: record.status || 'Purchased',
    paymentStatus: record.paymentStatus || '',
  };
}

function normalizeVehicleExpense(record, data) {
  const settings = data.settings;
  const date = record.date || nowIso();
  const amount = Number(record.amount);
  if (!(amount > 0)) throw badRequest('Expense amount must be greater than zero.');

  const currency = normalizeCurrency(
    data.exchangeRates,
    record.currency || settings.baseCurrency,
    settings.baseCurrency,
    date,
    'vehicle expense',
  );

  return {
    ...record,
    date,
    amount,
    paymentMethod: record.paymentMethod || 'Cash',
    currency: currency.currency,
    exchangeRate: currency.exchangeRate,
    baseCurrency: currency.baseCurrency,
    baseAmount: roundMoney(amount * currency.exchangeRate),
    deletedAt: record.deletedAt || null,
  };
}

function normalizeContainer(record, data) {
  const settings = data.settings;
  const departureDate = record.departureDate || nowIso();
  const containerCost = Number(record.containerCost ?? 0);
  if (containerCost < 0) throw badRequest('Container cost cannot be negative.');

  const currency = normalizeCurrency(
    data.exchangeRates,
    record.currency || settings.baseCurrency,
    settings.baseCurrency,
    departureDate,
    'container',
  );

  return {
    ...record,
    departureDate,
    estimatedArrival: record.estimatedArrival || departureDate,
    actualArrival: record.actualArrival || null,
    containerCost,
    currency: currency.currency,
    exchangeRate: currency.exchangeRate,
    baseCurrency: currency.baseCurrency,
    status: record.status || 'At Japan Port',
    vehicleIds: Array.isArray(record.vehicleIds) ? [...new Set(record.vehicleIds)] : [],
  };
}

export function validateContainerAssignments(data, container) {
  for (const vehicleId of container.vehicleIds || []) {
    if (!data.vehicles.some((vehicle) => vehicle.id === vehicleId)) {
      throw badRequest('One of the selected vehicles no longer exists.');
    }
    const other = data.containers.find(
      (entry) =>
        entry.id !== container.id && (entry.vehicleIds || []).includes(vehicleId),
    );
    if (other) {
      throw conflict(
        `A selected vehicle is already assigned to container ${other.containerNumber}.`,
      );
    }
  }
}

export function syncContainerVehicles(data, container, previousVehicleIds = [], previousContainerNumber = null) {
  const previous = new Set(previousVehicleIds);
  const current = new Set(container.vehicleIds || []);

  data.vehicles = data.vehicles.map((vehicle) => {
    const wasAssigned = previous.has(vehicle.id);
    const isAssigned = current.has(vehicle.id);
    if (!wasAssigned && !isAssigned) return vehicle;

    if (isAssigned) {
      return {
        ...vehicle,
        containerNumber: container.containerNumber,
        status: vehicle.status === 'Purchased' ? 'Assigned to Container' : vehicle.status,
        updatedAt: nowIso(),
      };
    }

    if (previousContainerNumber && vehicle.containerNumber === previousContainerNumber) {
      return {
        ...vehicle,
        containerNumber: '',
        status: vehicle.status === 'Assigned to Container' ? 'Purchased' : vehicle.status,
        updatedAt: nowIso(),
      };
    }

    return vehicle;
  });
}

function derivePayroll(record) {
  const items = Array.isArray(record.items) ? record.items : [];
  if (!items.length) return record;

  const normalizedItems = items.map((item) => {
    const baseSalary = Number(item.baseSalary || 0);
    const allowances = Number(item.allowances || 0);
    const bonuses = Number(item.bonuses || 0);
    const overtime = Number(item.overtime || 0);
    const deductions = Number(item.deductions || 0);
    const advances = Number(item.advances || 0);
    const otherAdjustments = Number(item.otherAdjustments || 0);
    const calculatedNet =
      baseSalary + allowances + bonuses + overtime - deductions - advances + otherAdjustments;

    return {
      id: item.id || newId('payitem'),
      employeeId: item.employeeId,
      employeeCode: item.employeeCode || '',
      employeeName: item.employeeName,
      baseSalary,
      allowances,
      bonuses,
      overtime,
      deductions,
      advances,
      otherAdjustments,
      netSalary: item.netSalary ?? calculatedNet,
      paidAmount: Number(item.paidAmount || 0),
      notes: item.notes || '',
    };
  });

  const sum = (field) => normalizedItems.reduce((total, item) => total + Number(item[field] || 0), 0);

  return {
    ...record,
    items: normalizedItems,
    totalEmployees: normalizedItems.length,
    grossSalary: roundMoney(sum('baseSalary') + sum('allowances') + sum('bonuses') + sum('overtime')),
    totalDeductions: roundMoney(sum('deductions')),
    totalBonuses: roundMoney(sum('bonuses')),
    totalOvertime: roundMoney(sum('overtime')),
    totalAdvances: roundMoney(sum('advances')),
    netPayroll: roundMoney(
      normalizedItems.reduce((total, item) => total + Number(item.netSalary || 0), 0),
    ),
  };
}

function normalizePayroll(record) {
  const date = record.date || nowIso();
  const month = date.slice(0, 7);
  const periodStart = record.periodStart || `${month}-01T00:00:00.000Z`;
  const periodEnd = record.periodEnd || date;

  const derived = derivePayroll({
    ...record,
    date,
    period: record.period || month,
    periodStart,
    periodEnd,
    status: record.status || 'Draft',
    paidAmount: Number(record.paidAmount || 0),
    notes: record.notes || '',
    baseCurrency: record.baseCurrency || 'USD',
    exchangeRate: Number(record.exchangeRate || 1),
  });

  if (derived.approvedAt && !derived.approvedBy) derived.approvedBy = derived.approvedBy || null;
  return derived;
}

const transactionSchema = z.object({
  scope: scopeField.optional(),
  title: requiredText('Title'),
  category: requiredText('Category'),
  categoryId: nullableTextField,
  amount: moneyFields.amount,
  currency: moneyFields.currency,
  date: moneyFields.date,
  paymentMethod: moneyFields.paymentMethod,
  type: transactionTypeField.optional(),
  description: optionalTextField,
  attachment: nullableTextField,
  attachmentDocumentId: nullableTextField,
  archived: optionalBooleanField,
  exchangeRate: moneyFields.exchangeRate,
  baseCurrency: moneyFields.baseCurrency,
  baseAmount: moneyFields.baseAmount,
});

const vehicleSchema = z.object({
  make: requiredText('Make'),
  model: requiredText('Model'),
  year: z.coerce.number().int().min(1900).max(2200),
  chassisNumber: requiredText('Chassis number'),
  purchasePrice: nonNegativeNumberField,
  currency: optionalTextField,
  auctionFees: nonNegativeNumberField.optional(),
  japanTransport: nonNegativeNumberField.optional(),
  exportFees: nonNegativeNumberField.optional(),
  shippingCost: nonNegativeNumberField.optional(),
  customs: nonNegativeNumberField.optional(),
  clearance: nonNegativeNumberField.optional(),
  irelandTransport: nonNegativeNumberField.optional(),
  otherCosts: nonNegativeNumberField.optional(),
  status: optionalTextField,
  containerNumber: optionalTextField,
  purchaseDate: optionalDateField,
  sellingPrice: optionalPositiveNumber(),
  sellingDate: nullableDateField,
  buyerName: optionalTextField,
  buyerContact: optionalTextField,
  paymentStatus: optionalTextField,
  salePaymentMethod: optionalTextField,
  saleNotes: optionalTextField,
  imageUrl: nullableTextField,
  photoDocumentId: nullableTextField,
  notes: optionalTextField,
  exchangeRate: z.coerce.number().finite().optional(),
  baseCurrency: optionalTextField,
  baseTotalCost: z.coerce.number().finite().optional(),
});

export const definitions = [
  {
    name: 'transactions',
    collection: 'transactions',
    idPrefix: 'tx',
    label: 'transaction',
    schema: transactionSchema,
    searchFields: ['title', 'description', 'category', 'paymentMethod'],
    sortFields: ['date', 'amount', 'createdAt', 'updatedAt', 'title'],
    defaultSort: { field: 'date', order: 'desc' },
    filter: (item, query) => {
      if (query.scope && item.scope !== query.scope) return false;
      if (query.type && item.type !== query.type) return false;
      if (query.categoryId && item.categoryId !== query.categoryId) return false;
      if (query.currency && item.currency !== query.currency) return false;

      const archived = query.archived === undefined ? false : String(query.archived) === 'true';
      if (Boolean(item.archived) !== archived) return false;

      if (query.from && new Date(item.date) < new Date(query.from)) return false;
      if (query.to && new Date(item.date) > new Date(query.to)) return false;
      return true;
    },
    beforeCreate: (body, { data }) => normalizeTransaction(body, data),
    beforeUpdate: (merged, { data }) => normalizeTransaction(merged, data),
    softDelete: true,
    auditLabel: 'transaction',
  },
  {
    name: 'categories',
    collection: 'categories',
    idPrefix: 'cat',
    label: 'category',
    schema: z.object({
      name: requiredText('Category name'),
      type: transactionTypeField,
      isArchived: booleanField.optional(),
    }),
    searchFields: ['name'],
    sortFields: ['name', 'type', 'createdAt', 'updatedAt'],
    defaultSort: { field: 'name', order: 'asc' },
    filter: (item, query) => {
      if (query.type && item.type !== query.type) return false;
      if (query.isArchived !== undefined && Boolean(item.isArchived) !== (String(query.isArchived) === 'true')) {
        return false;
      }
      return true;
    },
    beforeCreate: (body, { data }) => {
      const name = body.name.trim();
      const duplicate = data.categories.some(
        (category) => category.name.toLowerCase() === name.toLowerCase() && category.type === body.type,
      );
      if (duplicate) throw conflict(`A ${body.type} category named "${name}" already exists.`);
      return { ...body, name, isArchived: Boolean(body.isArchived) };
    },
    beforeUpdate: (merged, { data }) => {
      const name = merged.name.trim();
      const duplicate = data.categories.some(
        (category) =>
          category.id !== merged.id &&
          category.name.toLowerCase() === name.toLowerCase() &&
          category.type === merged.type,
      );
      if (duplicate) throw conflict(`A ${merged.type} category named "${name}" already exists.`);
      return { ...merged, name };
    },
    beforeDelete: (item, { data, query }) => {
      const used = [
        ...data.transactions.filter((transaction) => transaction.categoryId === item.id),
        ...data.budgets.filter((budget) => budget.categoryId === item.id),
      ];

      if (!used.length) return;

      const targetId = query.reassignToCategoryId;
      if (!targetId) {
        throw conflict(
          `This category is used by ${used.length} record(s). ` +
            'Pass reassignToCategoryId to move them before deleting.',
        );
      }

      const target = data.categories.find((category) => category.id === targetId);
      if (!target) throw notFound('The replacement category was not found.');

      for (const transaction of data.transactions) {
        if (transaction.categoryId === item.id) {
          transaction.categoryId = target.id;
          transaction.category = target.name;
          transaction.updatedAt = nowIso();
        }
      }
      for (const budget of data.budgets) {
        if (budget.categoryId === item.id) {
          budget.categoryId = target.id;
          budget.category = target.name;
          budget.updatedAt = nowIso();
        }
      }
    },
  },
  {
    name: 'budgets',
    collection: 'budgets',
    idPrefix: 'budget',
    label: 'budget',
    schema: z.object({
      name: requiredText('Budget name'),
      category: requiredText('Category'),
      categoryId: nullableTextField,
      amount: positiveNumberField,
      currency: optionalTextField,
      startDate: optionalDateField,
      endDate: optionalDateField,
      periodType: optionalTextField,
      notes: optionalTextField,
    }),
    searchFields: ['name', 'category', 'notes'],
    sortFields: ['name', 'amount', 'startDate', 'endDate', 'createdAt'],
    defaultSort: { field: 'startDate', order: 'desc' },
    beforeCreate: (body, { data }) => {
      const startDate = body.startDate || nowIso();
      const endDate = body.endDate || startDate;
      if (new Date(endDate) < new Date(startDate)) throw badRequest('Budget end date must be on or after its start date.');
      return {
        ...body,
        startDate,
        endDate,
        currency: (body.currency || data.settings.baseCurrency).toUpperCase(),
        periodType: body.periodType || 'Monthly',
        notes: body.notes || '',
      };
    },
    beforeUpdate: (merged) => {
      if (new Date(merged.endDate) < new Date(merged.startDate)) {
        throw badRequest('Budget end date must be on or after its start date.');
      }
      return { ...merged, currency: String(merged.currency || 'USD').toUpperCase() };
    },
  },
  {
    name: 'employees',
    collection: 'employees',
    idPrefix: 'emp',
    label: 'employee',
    schema: z.object({
      employeeId: requiredText('Employee ID'),
      name: requiredText('Employee name'),
      designation: requiredText('Designation'),
      department: optionalTextField,
      email: optionalTextField,
      phone: optionalTextField,
      address: optionalTextField,
      joiningDate: optionalDateField,
      baseSalary: nonNegativeNumberField,
      allowances: nonNegativeNumberField.optional(),
      deductions: nonNegativeNumberField.optional(),
      paymentMethod: optionalTextField,
      status: optionalTextField,
      bankDetails: optionalTextField,
      imageUrl: nullableTextField,
      photoDocumentId: nullableTextField,
      notes: optionalTextField,
    }),
    searchFields: ['name', 'employeeId', 'designation', 'department', 'email', 'phone'],
    sortFields: ['name', 'employeeId', 'joiningDate', 'baseSalary', 'createdAt'],
    defaultSort: { field: 'createdAt', order: 'desc' },
    filter: (item, query) => {
      if (query.department && item.department !== query.department) return false;
      if (query.status && item.status !== query.status) return false;
      return true;
    },
    beforeCreate: (body, { data }) => {
      const employeeId = body.employeeId.trim();
      if (data.employees.some((employee) => employee.employeeId.toLowerCase() === employeeId.toLowerCase())) {
        throw conflict(`Employee ID "${employeeId}" is already in use.`);
      }
      return {
        ...body,
        employeeId,
        name: body.name.trim(),
        joiningDate: body.joiningDate || nowIso(),
        allowances: body.allowances ?? 0,
        deductions: body.deductions ?? 0,
        paymentMethod: body.paymentMethod || 'Bank Transfer',
        status: body.status || 'Active',
        department: body.department || '',
      };
    },
    beforeUpdate: (merged, { data }) => {
      const employeeId = merged.employeeId.trim();
      if (
        data.employees.some(
          (employee) =>
            employee.id !== merged.id &&
            employee.employeeId.toLowerCase() === employeeId.toLowerCase(),
        )
      ) {
        throw conflict(`Employee ID "${employeeId}" is already in use.`);
      }
      return { ...merged, employeeId };
    },
  },
  {
    name: 'attendance',
    collection: 'attendance',
    idPrefix: 'att',
    label: 'attendance record',
    schema: z.object({
      employeeId: requiredText('Employee'),
      date: optionalDateField,
      status: attendanceStatusField.optional(),
      checkIn: nullableTextField,
      checkOut: nullableTextField,
      notes: optionalTextField,
    }),
    searchFields: ['employeeId', 'notes'],
    sortFields: ['date', 'createdAt', 'employeeId'],
    defaultSort: { field: 'date', order: 'desc' },
    filter: (item, query) => {
      if (query.employeeId && item.employeeId !== query.employeeId) return false;
      if (query.status && item.status !== query.status) return false;
      if (query.from && new Date(item.date) < new Date(query.from)) return false;
      if (query.to && new Date(item.date) > new Date(query.to)) return false;
      return true;
    },
    beforeCreate: (body, { data }) => {
      const date = body.date || nowIso();
      if (
        data.attendance.some(
          (record) => record.employeeId === body.employeeId && sameDay(record.date, date),
        )
      ) {
        throw conflict('Attendance for this employee on this date already exists.');
      }
      return { ...body, date, status: body.status || 'present', notes: body.notes || '' };
    },
    beforeUpdate: (merged, { data }) => {
      if (
        data.attendance.some(
          (record) =>
            record.id !== merged.id &&
            record.employeeId === merged.employeeId &&
            sameDay(record.date, merged.date),
        )
      ) {
        throw conflict('Attendance for this employee on this date already exists.');
      }
      return merged;
    },
  },
  {
    name: 'leave-requests',
    collection: 'leaveRequests',
    idPrefix: 'leave',
    label: 'leave request',
    schema: z.object({
      employeeId: requiredText('Employee'),
      leaveType: optionalTextField,
      startDate: dateField,
      endDate: dateField,
      days: nonNegativeNumberField.optional(),
      reason: optionalTextField,
      status: leaveStatusField.optional(),
      decidedBy: nullableTextField,
      decidedAt: nullableDateField,
      notes: optionalTextField,
      requestedAt: optionalDateField,
    }),
    searchFields: ['employeeId', 'leaveType', 'reason', 'notes'],
    sortFields: ['startDate', 'endDate', 'requestedAt', 'status'],
    defaultSort: { field: 'requestedAt', order: 'desc' },
    filter: (item, query) => {
      if (query.employeeId && item.employeeId !== query.employeeId) return false;
      if (query.status && item.status !== query.status) return false;
      if (query.from && new Date(item.endDate) < new Date(query.from)) return false;
      if (query.to && new Date(item.startDate) > new Date(query.to)) return false;
      return true;
    },
    beforeCreate: (body, { data }) => {
      if (new Date(body.endDate) < new Date(body.startDate)) {
        throw badRequest('Leave end date must be on or after its start date.');
      }
      const days = body.days ?? (
        Math.floor(
          (new Date(body.endDate) - new Date(body.startDate)) / (24 * 60 * 60 * 1000),
        ) + 1
      );
      const status = body.status || 'pending';
      const decided = status !== 'pending';
      return {
        ...body,
        leaveType: body.leaveType || 'Annual',
        days,
        status,
        reason: body.reason || '',
        notes: body.notes || '',
        requestedAt: body.requestedAt || nowIso(),
        decidedBy: decided ? body.decidedBy || data.account?.email || null : body.decidedBy || null,
        decidedAt: decided ? body.decidedAt || nowIso() : body.decidedAt || null,
      };
    },
    beforeUpdate: (merged, { data }) => {
      if (new Date(merged.endDate) < new Date(merged.startDate)) {
        throw badRequest('Leave end date must be on or after its start date.');
      }
      if (merged.status !== 'pending') {
        merged.decidedBy = merged.decidedBy || data.account?.email || null;
        merged.decidedAt = merged.decidedAt || nowIso();
      }
      return merged;
    },
  },
  {
    name: 'payroll',
    collection: 'payrollRecords',
    idPrefix: 'payroll',
    label: 'payroll record',
    schema: z.object({
      period: optionalTextField,
      periodStart: optionalDateField,
      periodEnd: optionalDateField,
      date: optionalDateField,
      status: payrollStatusField.optional(),
      totalEmployees: z.coerce.number().int().nonnegative().optional(),
      grossSalary: nonNegativeNumberField.optional(),
      totalDeductions: nonNegativeNumberField.optional(),
      totalBonuses: nonNegativeNumberField.optional(),
      totalOvertime: nonNegativeNumberField.optional(),
      totalAdvances: nonNegativeNumberField.optional(),
      netPayroll: nonNegativeNumberField.optional(),
      paidAmount: nonNegativeNumberField.optional(),
      approvedAt: nullableDateField,
      approvedBy: nullableTextField,
      sourceDocumentId: nullableTextField,
      baseCurrency: optionalTextField,
      exchangeRate: z.coerce.number().finite().positive().optional(),
      notes: optionalTextField,
      items: z.array(payrollItemSchema).optional(),
    }),
    searchFields: ['period', 'notes', 'approvedBy'],
    sortFields: ['period', 'date', 'netPayroll', 'paidAmount', 'createdAt'],
    defaultSort: { field: 'date', order: 'desc' },
    filter: (item, query) => {
      if (query.status && item.status !== query.status) return false;
      if (query.period && item.period !== query.period) return false;
      if (query.from && new Date(item.periodEnd) < new Date(query.from)) return false;
      if (query.to && new Date(item.periodStart) > new Date(query.to)) return false;
      return true;
    },
    beforeCreate: (body, { data }) => {
      const record = normalizePayroll(body);
      return {
        ...record,
        periodStart: record.periodStart || record.date,
        periodEnd: record.periodEnd || record.date,
        totalEmployees: record.totalEmployees ?? 0,
        grossSalary: record.grossSalary ?? 0,
        totalDeductions: record.totalDeductions ?? 0,
        totalBonuses: record.totalBonuses ?? 0,
        totalOvertime: record.totalOvertime ?? 0,
        totalAdvances: record.totalAdvances ?? 0,
        netPayroll: record.netPayroll ?? 0,
        paidAmount: record.paidAmount ?? 0,
        baseCurrency: record.baseCurrency || data.settings.baseCurrency,
      };
    },
    beforeUpdate: (merged) => normalizePayroll(merged),
  },
  {
    name: 'vehicles',
    collection: 'vehicles',
    idPrefix: 'veh',
    label: 'vehicle',
    schema: vehicleSchema,
    searchFields: ['make', 'model', 'chassisNumber', 'containerNumber', 'buyerName'],
    sortFields: ['make', 'model', 'year', 'purchaseDate', 'sellingDate', 'createdAt'],
    defaultSort: { field: 'createdAt', order: 'desc' },
    filter: (item, query) => {
      if (query.status && item.status !== query.status) return false;
      if (query.paymentStatus && item.paymentStatus !== query.paymentStatus) return false;
      if (query.containerNumber && item.containerNumber !== query.containerNumber) return false;
      if (query.sold !== undefined && item.status === 'Sold' !== (String(query.sold) === 'true')) return false;
      if (query.make && item.make !== query.make) return false;
      return true;
    },
    beforeCreate: (body, { data }) => {
      if (
        body.chassisNumber &&
        data.vehicles.some(
          (vehicle) => vehicle.chassisNumber.toLowerCase() === body.chassisNumber.toLowerCase(),
        )
      ) {
        throw conflict(`Chassis number "${body.chassisNumber}" already exists.`);
      }
      return normalizeVehicle(body, data);
    },
    beforeUpdate: (merged, { data }) => {
      if (
        data.vehicles.some(
          (vehicle) =>
            vehicle.id !== merged.id &&
            vehicle.chassisNumber.toLowerCase() === String(merged.chassisNumber).toLowerCase(),
        )
      ) {
        throw conflict(`Chassis number "${merged.chassisNumber}" already exists.`);
      }
      return normalizeVehicle(merged, data);
    },
  },
  {
    name: 'vehicle-expenses',
    collection: 'vehicleExpenses',
    idPrefix: 'vexp',
    label: 'vehicle expense',
    schema: z.object({
      vehicleId: requiredText('Vehicle'),
      category: requiredText('Category'),
      description: requiredText('Description'),
      amount: positiveNumberField,
      currency: optionalTextField,
      date: optionalDateField,
      paymentMethod: optionalTextField,
      notes: optionalTextField,
      receipt: nullableTextField,
      receiptDocumentId: nullableTextField,
      exchangeRate: z.coerce.number().finite().optional(),
      baseCurrency: optionalTextField,
      baseAmount: z.coerce.number().finite().optional(),
    }),
    searchFields: ['description', 'category', 'notes', 'vehicleId'],
    sortFields: ['date', 'amount', 'createdAt'],
    defaultSort: { field: 'date', order: 'desc' },
    filter: (item, query) => {
      if (query.vehicleId && item.vehicleId !== query.vehicleId) return false;
      if (query.category && item.category !== query.category) return false;
      if (query.from && new Date(item.date) < new Date(query.from)) return false;
      if (query.to && new Date(item.date) > new Date(query.to)) return false;
      return true;
    },
    beforeCreate: (body, { data }) => {
      if (!data.vehicles.some((vehicle) => vehicle.id === body.vehicleId)) {
        throw badRequest('The selected vehicle does not exist.');
      }
      return normalizeVehicleExpense(body, data);
    },
    beforeUpdate: (merged, { data }) => {
      if (!data.vehicles.some((vehicle) => vehicle.id === merged.vehicleId)) {
        throw badRequest('The selected vehicle does not exist.');
      }
      return normalizeVehicleExpense(merged, data);
    },
    softDelete: true,
    auditLabel: 'vehicle expense',
  },
  {
    name: 'containers',
    collection: 'containers',
    idPrefix: 'cont',
    label: 'container',
    schema: z.object({
      containerNumber: requiredText('Container number'),
      shippingCompany: requiredText('Shipping company'),
      departurePort: requiredText('Departure port'),
      destinationPort: requiredText('Destination port'),
      departureDate: optionalDateField,
      estimatedArrival: optionalDateField,
      actualArrival: nullableDateField,
      containerCost: nonNegativeNumberField,
      currency: optionalTextField,
      status: optionalTextField,
      vehicleIds: stringListField,
      notes: optionalTextField,
      exchangeRate: z.coerce.number().finite().optional(),
      baseCurrency: optionalTextField,
    }),
    searchFields: ['containerNumber', 'shippingCompany', 'departurePort', 'destinationPort', 'notes'],
    sortFields: ['containerNumber', 'departureDate', 'estimatedArrival', 'createdAt'],
    defaultSort: { field: 'departureDate', order: 'desc' },
    filter: (item, query) => {
      if (query.status && item.status !== query.status) return false;
      if (query.shippingCompany && item.shippingCompany !== query.shippingCompany) return false;
      if (query.vehicleId && !(item.vehicleIds || []).includes(query.vehicleId)) return false;
      return true;
    },
    beforeCreate: (body, { data }) => {
      if (
        data.containers.some(
          (container) =>
            container.containerNumber.toLowerCase() === body.containerNumber.toLowerCase(),
        )
      ) {
        throw conflict(`Container "${body.containerNumber}" already exists.`);
      }
      const normalized = normalizeContainer(body, data);
      validateContainerAssignments(data, normalized);
      return normalized;
    },
    afterCreate: (item, { data }) => {
      syncContainerVehicles(data, item);
    },
    beforeUpdate: (merged, { data }) => {
      if (
        data.containers.some(
          (container) =>
            container.id !== merged.id &&
            container.containerNumber.toLowerCase() === String(merged.containerNumber).toLowerCase(),
        )
      ) {
        throw conflict(`Container "${merged.containerNumber}" already exists.`);
      }
      const normalized = normalizeContainer(merged, data);
      validateContainerAssignments(data, normalized);
      return normalized;
    },
    afterUpdate: (item, { data, existing }) => {
      syncContainerVehicles(
        data,
        item,
        existing.vehicleIds || [],
        existing.containerNumber || null,
      );
    },
    beforeDelete: (item, { data }) => {
      syncContainerVehicles(data, { ...item, vehicleIds: [] }, item.vehicleIds || [], item.containerNumber || null);
    },
  },
  {
    name: 'notifications',
    collection: 'notifications',
    idPrefix: 'notif',
    label: 'notification',
    schema: z.object({
      title: requiredText('Title'),
      message: requiredText('Message'),
      date: optionalDateField,
      read: booleanField.optional(),
      type: optionalTextField,
      entityType: nullableTextField,
      entityId: nullableTextField,
    }),
    searchFields: ['title', 'message', 'type'],
    sortFields: ['date', 'createdAt', 'title'],
    defaultSort: { field: 'date', order: 'desc' },
    filter: (item, query) => {
      if (query.read !== undefined && Boolean(item.read) !== (String(query.read) === 'true')) return false;
      if (query.type && item.type !== query.type) return false;
      return true;
    },
    beforeCreate: (body) => ({
      ...body,
      date: body.date || nowIso(),
      read: Boolean(body.read),
      type: body.type || 'general',
    }),
  },
  {
    name: 'exchange-rates',
    collection: 'exchangeRates',
    idPrefix: 'rate',
    label: 'exchange rate',
    schema: z.object({
      fromCurrency: requiredText('From currency'),
      toCurrency: requiredText('To currency'),
      rate: positiveNumberField,
      effectiveDate: optionalDateField,
      note: optionalTextField,
    }),
    searchFields: ['fromCurrency', 'toCurrency', 'note'],
    sortFields: ['effectiveDate', 'fromCurrency', 'toCurrency', 'createdAt'],
    defaultSort: { field: 'effectiveDate', order: 'desc' },
    filter: (item, query) => {
      if (query.fromCurrency && item.fromCurrency !== query.fromCurrency) return false;
      if (query.toCurrency && item.toCurrency !== query.toCurrency) return false;
      return true;
    },
    beforeCreate: (body, { data }) => {
      const fromCurrency = body.fromCurrency.toUpperCase();
      const toCurrency = body.toCurrency.toUpperCase();
      const effectiveDate = body.effectiveDate || nowIso();
      if (fromCurrency === toCurrency) throw badRequest('Choose two different currencies.');
      if (body.rate <= 0) throw badRequest('The exchange rate must be greater than zero.');
      if (
        data.exchangeRates.some(
          (rate) =>
            rate.fromCurrency === fromCurrency &&
            rate.toCurrency === toCurrency &&
            sameDay(rate.effectiveDate, effectiveDate),
        )
      ) {
        throw conflict(`A ${fromCurrency} to ${toCurrency} rate already exists for that date.`);
      }
      return {
        ...body,
        fromCurrency,
        toCurrency,
        effectiveDate,
        note: body.note || '',
      };
    },
    beforeUpdate: (merged, { data }) => {
      const fromCurrency = merged.fromCurrency.toUpperCase();
      const toCurrency = merged.toCurrency.toUpperCase();
      if (fromCurrency === toCurrency) throw badRequest('Choose two different currencies.');
      if (
        data.exchangeRates.some(
          (rate) =>
            rate.id !== merged.id &&
            rate.fromCurrency === fromCurrency &&
            rate.toCurrency === toCurrency &&
            sameDay(rate.effectiveDate, merged.effectiveDate),
        )
      ) {
        throw conflict(`A ${fromCurrency} to ${toCurrency} rate already exists for that date.`);
      }
      return { ...merged, fromCurrency, toCurrency };
    },
  },
  {
    name: 'audit-logs',
    collection: 'auditLogs',
    idPrefix: 'audit',
    label: 'audit log',
    readOnly: true,
    searchFields: ['action', 'entityType', 'entityId', 'description', 'actor'],
    sortFields: ['timestamp', 'action', 'entityType'],
    defaultSort: { field: 'timestamp', order: 'desc' },
    filter: (item, query) => {
      if (query.action && item.action !== query.action) return false;
      if (query.entityType && item.entityType !== query.entityType) return false;
      if (query.entityId && item.entityId !== query.entityId) return false;
      if (query.actor && item.actor !== query.actor) return false;
      return true;
    },
  },
];

export const definitionsByName = new Map(definitions.map((definition) => [definition.name, definition]));
