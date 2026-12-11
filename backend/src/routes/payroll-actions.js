import express from 'express';
import { z } from 'zod';

import { asyncHandler } from '../lib/async-handler.js';
import { badRequest, conflict, notFound } from '../lib/errors.js';
import { newId, nowIso, roundMoney } from '../lib/utils.js';
import { appendAuditLog } from '../services/audit.js';

const paymentSchema = z.object({
  amount: z.coerce.number().finite().nonnegative(),
  notes: z.string().trim().optional(),
});

const generateSchema = z.object({
  period: z.string().trim().optional(),
  periodStart: z.union([z.string(), z.date()]).optional(),
  periodEnd: z.union([z.string(), z.date()]).optional(),
  date: z.union([z.string(), z.date()]).optional(),
  employeeIds: z.array(z.string()).optional(),
  notes: z.string().trim().optional(),
});

function startOfMonthIso(date) {
  const value = new Date(date);
  return new Date(Date.UTC(value.getUTCFullYear(), value.getUTCMonth(), 1)).toISOString();
}

function endOfMonthIso(date) {
  const value = new Date(date);
  return new Date(
    Date.UTC(value.getUTCFullYear(), value.getUTCMonth() + 1, 0, 23, 59, 59, 999),
  ).toISOString();
}

export function createPayrollActionsRouter({ store }) {
  const router = express.Router();

  router.post('/generate', asyncHandler(async (req, res) => {
    const body = generateSchema.parse(req.body ?? {});
    const date = body.date ? new Date(body.date) : new Date();
    if (Number.isNaN(date.getTime())) throw badRequest('Invalid payroll date.');
    const period = body.period || date.toISOString().slice(0, 7);
    const periodStart = body.periodStart
      ? new Date(body.periodStart).toISOString()
      : startOfMonthIso(date);
    const periodEnd = body.periodEnd
      ? new Date(body.periodEnd).toISOString()
      : endOfMonthIso(date);

    if (new Date(periodEnd) < new Date(periodStart)) {
      throw badRequest('The payroll end date must be on or after the start date.');
    }

    let record;
    await store.mutate((data) => {
      const wanted = body.employeeIds ? new Set(body.employeeIds) : null;
      const employees = data.employees.filter((employee) => {
        if (employee.status && employee.status !== 'Active') return false;
        if (wanted && !wanted.has(employee.id) && !wanted.has(employee.employeeId)) return false;
        return true;
      });

      if (!employees.length) {
        throw badRequest('There are no active employees to include in this payroll.');
      }

      const items = employees.map((employee) => {
        const baseSalary = Number(employee.baseSalary || 0);
        const allowances = Number(employee.allowances || 0);
        const deductions = Number(employee.deductions || 0);
        return {
          id: `payitem-${employee.id}`,
          employeeId: employee.employeeId,
          employeeCode: employee.employeeId,
          employeeName: employee.name,
          baseSalary,
          allowances,
          bonuses: 0,
          overtime: 0,
          deductions,
          advances: 0,
          otherAdjustments: 0,
          netSalary: roundMoney(baseSalary + allowances - deductions),
          paidAmount: 0,
          notes: '',
        };
      });

      const sum = (field) => items.reduce((total, item) => total + Number(item[field] || 0), 0);
      const now = nowIso();

      record = {
        id: newId('payroll'),
        period,
        periodStart,
        periodEnd,
        date: date.toISOString(),
        status: 'Draft',
        totalEmployees: items.length,
        grossSalary: roundMoney(sum('baseSalary') + sum('allowances')),
        totalDeductions: roundMoney(sum('deductions')),
        totalBonuses: 0,
        totalOvertime: 0,
        totalAdvances: 0,
        netPayroll: roundMoney(sum('netSalary')),
        paidAmount: 0,
        approvedAt: null,
        approvedBy: null,
        sourceDocumentId: null,
        baseCurrency: data.settings.baseCurrency,
        exchangeRate: 1,
        notes: body.notes || '',
        items,
        createdAt: now,
        updatedAt: now,
      };

      data.payrollRecords.push(record);

      appendAuditLog(data, {
        action: 'Created',
        entityType: 'payrollRecords',
        entityId: record.id,
        description: `Generated draft payroll for ${record.period}`,
        actor: data.account?.email || 'Owner',
      });
    });

    res.status(201).json({ item: record });
  }));

  router.post('/:id/approve', asyncHandler(async (req, res) => {
    let record;
    await store.mutate((data) => {
      const index = data.payrollRecords.findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound('Payroll record not found.');
      const existing = data.payrollRecords[index];
      if (existing.status === 'Cancelled') throw conflict('A cancelled payroll cannot be approved.');

      record = {
        ...existing,
        status: 'Approved',
        approvedAt: nowIso(),
        approvedBy: data.account?.email || 'Owner',
        updatedAt: nowIso(),
      };
      data.payrollRecords[index] = record;

      appendAuditLog(data, {
        action: 'Approved',
        entityType: 'payrollRecords',
        entityId: record.id,
        description: `Approved payroll for ${record.period}`,
        actor: data.account?.email || 'Owner',
      });
    });
    res.json({ item: record });
  }));

  router.post('/:id/pay', asyncHandler(async (req, res) => {
    const body = paymentSchema.parse(req.body ?? {});
    let record;

    await store.mutate((data) => {
      const index = data.payrollRecords.findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound('Payroll record not found.');
      const existing = data.payrollRecords[index];
      if (existing.status === 'Cancelled') throw conflict('A cancelled payroll cannot be paid.');
      if (existing.status === 'Draft') throw conflict('Approve the payroll before recording a payment.');

      const net = Number(existing.netPayroll || 0);
      const paid = roundMoney(Math.min(Number(existing.paidAmount || 0) + body.amount, net));
      const remaining = roundMoney(net - paid);

      record = {
        ...existing,
        paidAmount: paid,
        status: remaining <= 0 ? 'Paid' : 'Partially Paid',
        notes: body.notes ? `${existing.notes ? `${existing.notes}\n` : ''}${body.notes}` : existing.notes,
        updatedAt: nowIso(),
      };
      data.payrollRecords[index] = record;

      appendAuditLog(data, {
        action: 'Paid',
        entityType: 'payrollRecords',
        entityId: record.id,
        description: `Recorded ${body.amount} payment against payroll ${record.period}`,
        actor: data.account?.email || 'Owner',
      });
    });

    res.json({ item: record });
  }));

  router.post('/:id/cancel', asyncHandler(async (req, res) => {
    let record;
    await store.mutate((data) => {
      const index = data.payrollRecords.findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound('Payroll record not found.');
      const existing = data.payrollRecords[index];
      if (Number(existing.paidAmount || 0) > 0) {
        throw conflict('A payroll with recorded payments cannot be cancelled.');
      }

      record = { ...existing, status: 'Cancelled', updatedAt: nowIso() };
      data.payrollRecords[index] = record;

      appendAuditLog(data, {
        action: 'Cancelled',
        entityType: 'payrollRecords',
        entityId: record.id,
        description: `Cancelled payroll for ${record.period}`,
        actor: data.account?.email || 'Owner',
      });
    });
    res.json({ item: record });
  }));

  router.patch('/:id/items/:itemId', asyncHandler(async (req, res) => {
    let record;
    await store.mutate((data) => {
      const index = data.payrollRecords.findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound('Payroll record not found.');
      const existing = data.payrollRecords[index];
      if (existing.status !== 'Draft') throw conflict('Only draft payroll items can be edited.');

      const itemIndex = (existing.items || []).findIndex((item) => item.id === req.params.itemId);
      if (itemIndex < 0) throw notFound('Payroll item not found.');

      const allowed = [
        'baseSalary',
        'allowances',
        'bonuses',
        'overtime',
        'deductions',
        'advances',
        'otherAdjustments',
        'paidAmount',
        'notes',
      ];
      const patch = {};
      for (const key of allowed) {
        if (req.body?.[key] !== undefined) patch[key] = Number(req.body[key]);
      }
      if (!Object.keys(patch).length) throw badRequest('No editable payroll item fields were provided.');

      const items = existing.items.map((item, position) => {
        if (position !== itemIndex) return item;
        const merged = { ...item, ...patch };
        const calculated =
          Number(merged.baseSalary) +
          Number(merged.allowances) +
          Number(merged.bonuses) +
          Number(merged.overtime) -
          Number(merged.deductions) -
          Number(merged.advances) +
          Number(merged.otherAdjustments);
        return { ...merged, netSalary: patch.netSalary ?? calculated };
      });

      const sum = (field) => items.reduce((total, item) => total + Number(item[field] || 0), 0);
      record = {
        ...existing,
        items,
        totalEmployees: items.length,
        grossSalary: roundMoney(
          sum('baseSalary') + sum('allowances') + sum('bonuses') + sum('overtime'),
        ),
        totalDeductions: roundMoney(sum('deductions')),
        totalBonuses: roundMoney(sum('bonuses')),
        totalOvertime: roundMoney(sum('overtime')),
        totalAdvances: roundMoney(sum('advances')),
        netPayroll: roundMoney(
          items.reduce((total, item) => total + Number(item.netSalary || 0), 0),
        ),
        updatedAt: nowIso(),
      };
      data.payrollRecords[index] = record;
    });
    res.json({ item: record });
  }));

  return router;
}
