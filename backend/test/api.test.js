import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { after, before, test } from 'node:test';

import { createApp } from '../src/app.js';
import { JsonStore, emptyData } from '../src/data/store.js';

let server;
let baseUrl;
let store;
let tempDir;
let token;
let recoveryCode;

const testConfig = {
  nodeEnv: 'test',
  isProduction: false,
  host: '127.0.0.1',
  port: 0,
  jwtExpiresIn: '1h',
  corsOrigin: '*',
  maxUploadBytes: 5 * 1024 * 1024,
  logFormat: 'off',
};

async function request(method, route, { body, auth = true, headers = {} } = {}) {
  const response = await fetch(`${baseUrl}/api${route}`, {
    method,
    headers: {
      ...(body !== undefined ? { 'content-type': 'application/json' } : {}),
      ...(auth && token ? { authorization: `Bearer ${token}` } : {}),
      ...headers,
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });

  const text = await response.text();
  let data;
  try {
    data = text ? JSON.parse(text) : null;
  } catch {
    data = text;
  }
  return { status: response.status, data, headers: response.headers };
}

async function uploadDocument(name, contents) {
  const form = new FormData();
  form.append('file', new Blob([contents], { type: 'text/plain' }), name);
  form.append('category', 'Company Documents');

  const response = await fetch(`${baseUrl}/api/documents`, {
    method: 'POST',
    headers: { authorization: `Bearer ${token}` },
    body: form,
  });
  const data = await response.json();
  return { status: response.status, data };
}

before(async () => {
  tempDir = await fs.mkdtemp(path.join(os.tmpdir(), 'muallim-backend-'));
  store = new JsonStore({
    file: path.join(tempDir, 'muallim.json'),
    seed: () => emptyData(),
  });
  await store.init();

  const config = {
    ...testConfig,
    jwtSecret: 'test-secret-with-enough-entropy-for-tests',
    dataDir: tempDir,
    uploadsDir: path.join(tempDir, 'uploads'),
    dbFile: path.join(tempDir, 'muallim.json'),
  };

  const app = createApp({ store, config });
  await new Promise((resolve) => {
    server = app.listen(0, '127.0.0.1', resolve);
  });
  const address = server.address();
  baseUrl = `http://127.0.0.1:${address.port}`;
});

after(async () => {
  if (server) await new Promise((resolve) => server.close(resolve));
  if (tempDir) await fs.rm(tempDir, { recursive: true, force: true });
});

test('health endpoint is public', async () => {
  const response = await request('GET', '/health', { auth: false });
  assert.equal(response.status, 200);
  assert.equal(response.data.status, 'ok');
});

test('setup is required, protected routes reject anonymous requests', async () => {
  const status = await request('GET', '/auth/status', { auth: false });
  assert.equal(status.status, 200);
  assert.equal(status.data.needsSetup, true);

  const protectedResponse = await request('GET', '/transactions', { auth: false });
  assert.equal(protectedResponse.status, 401);
});

test('workspace setup validates input and creates owner + recovery code', async () => {
  const invalid = await request('POST', '/auth/setup', {
    auth: false,
    body: {
      businessName: 'Muallim Trading',
      ownerName: 'Owner',
      email: 'owner@example.com',
      password: 'short',
      baseCurrency: 'USD',
    },
  });
  assert.equal(invalid.status, 400);

  const response = await request('POST', '/auth/setup', {
    auth: false,
    body: {
      businessName: 'Muallim Trading',
      ownerName: 'Test Owner',
      email: 'Owner@Example.com',
      password: 'Password123',
      baseCurrency: 'USD',
    },
  });

  assert.equal(response.status, 201);
  assert.ok(response.data.token);
  assert.equal(response.data.user.email, 'owner@example.com');
  assert.match(response.data.recoveryCode, /^[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$/);
  assert.ok(response.data.settings.setupCompleted);
  assert.ok(store.snapshot().categories.length >= 19);

  token = response.data.token;
  recoveryCode = response.data.recoveryCode;

  const duplicate = await request('POST', '/auth/setup', {
    auth: false,
    body: {
      ownerName: 'Other',
      email: 'other@example.com',
      password: 'Password123',
    },
  });
  assert.equal(duplicate.status, 409);
});

test('login rejects bad passwords and returns a working session', async () => {
  const bad = await request('POST', '/auth/login', {
    auth: false,
    body: { email: 'owner@example.com', password: 'WrongPassword1' },
  });
  assert.equal(bad.status, 401);

  const good = await request('POST', '/auth/login', {
    auth: false,
    body: { email: 'OWNER@example.com', password: 'Password123' },
  });
  assert.equal(good.status, 200);
  assert.ok(good.data.token);

  token = good.data.token;
  const me = await request('GET', '/auth/me');
  assert.equal(me.status, 200);
  assert.equal(me.data.user.email, 'owner@example.com');
});

test('categories support CRUD and duplicate protection', async () => {
  const created = await request('POST', '/categories', {
    body: { name: 'Consulting', type: 'income' },
  });
  assert.equal(created.status, 201);
  assert.ok(created.data.item.id);

  const duplicate = await request('POST', '/categories', {
    body: { name: 'consulting', type: 'income' },
  });
  assert.equal(duplicate.status, 409);

  const listed = await request('GET', '/categories?type=income&search=consult');
  assert.equal(listed.status, 200);
  assert.equal(listed.data.total, 1);

  const updated = await request('PATCH', `/categories/${created.data.item.id}`, {
    body: { name: 'Consulting Services' },
  });
  assert.equal(updated.status, 200);
  assert.equal(updated.data.item.name, 'Consulting Services');
});

test('transactions enforce currency rates and compute normalized amounts', async () => {
  const usd = await request('POST', '/transactions', {
    body: {
      title: 'Client payment',
      category: 'Consulting Services',
      amount: 500,
      currency: 'USD',
      type: 'income',
      date: '2026-01-15T00:00:00.000Z',
    },
  });
  assert.equal(usd.status, 201);
  assert.equal(usd.data.item.baseAmount, 500);
  assert.equal(usd.data.item.exchangeRate, 1);

  const missingRate = await request('POST', '/transactions', {
    body: {
      title: 'Euro expense',
      category: 'Office',
      amount: 100,
      currency: 'EUR',
      type: 'expense',
      date: '2026-01-15T00:00:00.000Z',
    },
  });
  assert.equal(missingRate.status, 400);
  assert.equal(missingRate.data.error.code, 'missing_exchange_rate');

  const rate = await request('POST', '/exchange-rates', {
    body: {
      fromCurrency: 'EUR',
      toCurrency: 'USD',
      rate: 1.1,
      effectiveDate: '2026-01-01T00:00:00.000Z',
    },
  });
  assert.equal(rate.status, 201);

  const duplicateRate = await request('POST', '/exchange-rates', {
    body: {
      fromCurrency: 'EUR',
      toCurrency: 'USD',
      rate: 1.2,
      effectiveDate: '2026-01-01T12:00:00.000Z',
    },
  });
  assert.equal(duplicateRate.status, 409);

  const euro = await request('POST', '/transactions', {
    body: {
      title: 'Euro expense',
      category: 'Office',
      amount: 100,
      currency: 'EUR',
      type: 'expense',
      scope: 'company',
      date: '2026-01-15T00:00:00.000Z',
    },
  });
  assert.equal(euro.status, 201);
  assert.equal(euro.data.item.baseAmount, 110);
  assert.equal(euro.data.item.exchangeRate, 1.1);

  const invalid = await request('POST', '/transactions', {
    body: { title: '', category: 'Office', amount: 0 },
  });
  assert.equal(invalid.status, 422);

  const personal = await request('GET', '/transactions?scope=personal');
  assert.equal(personal.status, 200);
  assert.equal(personal.data.total, 1);

  const company = await request('GET', '/transactions?scope=company');
  assert.equal(company.data.total, 1);
});

test('dashboard and financial reports aggregate real data', async () => {
  const dashboard = await request('GET', '/reports/dashboard');
  assert.equal(dashboard.status, 200);
  assert.equal(dashboard.data.baseCurrency, 'USD');
  assert.equal(dashboard.data.totals.personal.income, 500);
  assert.equal(dashboard.data.totals.company.expense, 110);
  assert.equal(dashboard.data.totals.combined.net, 390);
  assert.ok(dashboard.data.monthly.length === 6);

  const financial = await request(
    'GET',
    '/reports/financial?from=2026-01-01&to=2026-12-31&scope=all',
  );
  assert.equal(financial.status, 200);
  assert.equal(financial.data.totals.income, 500);
  assert.equal(financial.data.totals.expense, 110);
  assert.ok(financial.data.byCategory.length >= 2);
});

test('employees, attendance and leave requests are validated', async () => {
  const employee = await request('POST', '/employees', {
    body: {
      employeeId: 'EMP-001',
      name: 'Amina Ali',
      designation: 'Accountant',
      baseSalary: 2500,
      joiningDate: '2025-06-01T00:00:00.000Z',
    },
  });
  assert.equal(employee.status, 201);
  assert.equal(employee.data.item.status, 'Active');

  const duplicate = await request('POST', '/employees', {
    body: {
      employeeId: 'emp-001',
      name: 'Duplicate',
      designation: 'Clerk',
      baseSalary: 1000,
    },
  });
  assert.equal(duplicate.status, 409);

  const attendance = await request('POST', '/attendance', {
    body: {
      employeeId: employee.data.item.id,
      date: '2026-02-02T00:00:00.000Z',
      status: 'present',
    },
  });
  assert.equal(attendance.status, 201);

  const duplicateAttendance = await request('POST', '/attendance', {
    body: {
      employeeId: employee.data.item.id,
      date: '2026-02-02T09:00:00.000Z',
      status: 'late',
    },
  });
  assert.equal(duplicateAttendance.status, 409);

  const leave = await request('POST', '/leave-requests', {
    body: {
      employeeId: employee.data.item.id,
      leaveType: 'Annual',
      startDate: '2026-03-01T00:00:00.000Z',
      endDate: '2026-03-03T00:00:00.000Z',
      reason: 'Family trip',
    },
  });
  assert.equal(leave.status, 201);
  assert.equal(leave.data.item.days, 3);
  assert.equal(leave.data.item.status, 'pending');

  const approved = await request('PATCH', `/leave-requests/${leave.data.item.id}`, {
    body: { status: 'approved' },
  });
  assert.equal(approved.status, 200);
  assert.equal(approved.data.item.status, 'approved');
  assert.ok(approved.data.item.decidedAt);
});

test('vehicles, expenses, containers and sales work end to end', async () => {
  const vehicle = await request('POST', '/vehicles', {
    body: {
      make: 'Toyota',
      model: 'Corolla',
      year: 2020,
      chassisNumber: 'JTDBR32E720123456',
      purchasePrice: 8000,
      auctionFees: 500,
      shippingCost: 1200,
      currency: 'USD',
      purchaseDate: '2026-01-10T00:00:00.000Z',
    },
  });
  assert.equal(vehicle.status, 201);
  assert.equal(vehicle.data.item.baseTotalCost, 9700);

  const duplicate = await request('POST', '/vehicles', {
    body: {
      make: 'Toyota',
      model: 'Corolla',
      year: 2021,
      chassisNumber: 'jtdbr32e720123456',
      purchasePrice: 7000,
    },
  });
  assert.equal(duplicate.status, 409);

  const expense = await request('POST', '/vehicle-expenses', {
    body: {
      vehicleId: vehicle.data.item.id,
      category: 'Repair',
      description: 'Brake pads',
      amount: 200,
      currency: 'USD',
      date: '2026-01-20T00:00:00.000Z',
    },
  });
  assert.equal(expense.status, 201);
  assert.equal(expense.data.item.baseAmount, 200);

  const container = await request('POST', '/containers', {
    body: {
      containerNumber: 'MSKU1234567',
      shippingCompany: 'Maersk',
      departurePort: 'Yokohama',
      destinationPort: 'Dublin',
      departureDate: '2026-01-05T00:00:00.000Z',
      estimatedArrival: '2026-02-20T00:00:00.000Z',
      containerCost: 1500,
      currency: 'USD',
      vehicleIds: [vehicle.data.item.id],
    },
  });
  assert.equal(container.status, 201);
  assert.equal(container.data.item.status, 'At Japan Port');

  const sold = await request('POST', `/vehicles/${vehicle.data.item.id}/sell`, {
    body: {
      sellingPrice: 12000,
      buyerName: 'John Buyer',
      paymentStatus: 'Paid',
    },
  });
  assert.equal(sold.status, 200);
  assert.equal(sold.data.item.status, 'Sold');
  assert.equal(sold.data.item.sellingPrice, 12000);

  const soldAgain = await request('POST', `/vehicles/${vehicle.data.item.id}/sell`, {
    body: { sellingPrice: 13000 },
  });
  assert.equal(soldAgain.status, 409);
});

test('payroll derives totals, approves and records payments', async () => {
  const payroll = await request('POST', '/payroll', {
    body: {
      period: '2026-02',
      periodStart: '2026-02-01T00:00:00.000Z',
      periodEnd: '2026-02-28T00:00:00.000Z',
      date: '2026-02-28T00:00:00.000Z',
      items: [
        {
          employeeId: 'EMP-001',
          employeeCode: 'EMP-001',
          employeeName: 'Amina Ali',
          baseSalary: 2500,
          allowances: 200,
          deductions: 100,
        },
        {
          employeeId: 'EMP-002',
          employeeCode: 'EMP-002',
          employeeName: 'Sara Ahmed',
          baseSalary: 2000,
          bonuses: 150,
        },
      ],
    },
  });
  assert.equal(payroll.status, 201);
  assert.equal(payroll.data.item.totalEmployees, 2);
  assert.equal(payroll.data.item.grossSalary, 4850);
  assert.equal(payroll.data.item.netPayroll, 4750);

  const paidBeforeApproval = await request('POST', `/payroll/${payroll.data.item.id}/pay`, {
    body: { amount: 100 },
  });
  assert.equal(paidBeforeApproval.status, 409);

  const approved = await request('POST', `/payroll/${payroll.data.item.id}/approve`);
  assert.equal(approved.status, 200);
  assert.equal(approved.data.item.status, 'Approved');

  const partial = await request('POST', `/payroll/${payroll.data.item.id}/pay`, {
    body: { amount: 1000 },
  });
  assert.equal(partial.status, 200);
  assert.equal(partial.data.item.status, 'Partially Paid');
  assert.equal(partial.data.item.paidAmount, 1000);

  const full = await request('POST', `/payroll/${payroll.data.item.id}/pay`, {
    body: { amount: 10000 },
  });
  assert.equal(full.status, 200);
  assert.equal(full.data.item.status, 'Paid');
  assert.equal(full.data.item.paidAmount, 4750);
});

test('documents upload, download and strip embedded bytes from lists', async () => {
  const contents = 'Muallim Group document contents';
  const uploaded = await uploadDocument('notes.txt', contents);
  assert.equal(uploaded.status, 201);
  assert.equal(uploaded.data.item.name, 'notes.txt');
  assert.equal(uploaded.data.item.extension, 'txt');
  assert.equal(uploaded.data.item.hasBytes, true);
  assert.equal(uploaded.data.item.bytesBase64, undefined);

  const list = await request('GET', '/documents');
  assert.equal(list.status, 200);
  assert.equal(list.data.items.length, 1);
  assert.equal(list.data.items[0].bytesBase64, undefined);

  const withBytes = await request('GET', `/documents/${uploaded.data.item.id}?includeBytes=true`);
  assert.equal(withBytes.status, 200);
  assert.ok(withBytes.data.item.bytesBase64);

  const download = await fetch(`${baseUrl}/api/documents/${uploaded.data.item.id}/download`, {
    headers: { authorization: `Bearer ${token}` },
  });
  assert.equal(download.status, 200);
  assert.equal(await download.text(), contents);
});

test('settings can be read and patched', async () => {
  const patched = await request('PATCH', '/settings', {
    body: {
      tagline: 'Trade. Grow. Repeat.',
      ownerPhone: '+353 123 4567',
    },
  });
  assert.equal(patched.status, 200);
  assert.equal(patched.data.settings.tagline, 'Trade. Grow. Repeat.');

  const settings = await request('GET', '/settings');
  assert.equal(settings.status, 200);
  assert.equal(settings.data.settings.ownerPhone, '+353 123 4567');
});

test('state snapshot and backup round-trip preserves data', async () => {
  const state = await request('GET', '/state');
  assert.equal(state.status, 200);
  assert.ok(Array.isArray(state.data.appState.personalTransactions));
  assert.equal(state.data.appState.companyTransactions.length, 1);
  assert.ok(state.data.appState.settings.setupCompleted);

  const backup = await request('GET', '/backup');
  assert.equal(backup.status, 200);
  assert.equal(backup.data.format, 'muallim-backup');
  assert.ok(backup.data.appState.employees.length >= 1);

  const added = await request('POST', '/transactions', {
    body: {
      title: 'Temporary record',
      category: 'Other',
      amount: 50,
      currency: 'USD',
      type: 'expense',
    },
  });
  assert.equal(added.status, 201);

  const restored = await request('POST', '/backup/restore', {
    body: backup.data,
  });
  assert.equal(restored.status, 200);
  assert.equal(restored.data.appState.personalTransactions.length, state.data.appState.personalTransactions.length);
  assert.equal(
    restored.data.appState.personalTransactions.some((transaction) => transaction.title === 'Temporary record'),
    false,
  );
});

test('payroll generation uses active employees and computes draft totals', async () => {
  const active = await request('POST', '/employees', {
    body: {
      employeeId: 'EMP-201',
      name: 'Generate Active',
      designation: 'Engineer',
      baseSalary: 3000,
      allowances: 250,
      deductions: 50,
      status: 'Active',
    },
  });
  assert.equal(active.status, 201);

  const inactive = await request('POST', '/employees', {
    body: {
      employeeId: 'EMP-202',
      name: 'Generate Inactive',
      designation: 'Former Engineer',
      baseSalary: 4000,
      status: 'Inactive',
    },
  });
  assert.equal(inactive.status, 201);

  const generated = await request('POST', '/payroll/generate', {
    body: {
      period: '2026-04',
      date: '2026-04-15T00:00:00.000Z',
      employeeIds: [active.data.item.id, inactive.data.item.id],
    },
  });

  assert.equal(generated.status, 201);
  assert.equal(generated.data.item.status, 'Draft');
  assert.equal(generated.data.item.period, '2026-04');
  assert.equal(generated.data.item.totalEmployees, 1);
  assert.equal(generated.data.item.grossSalary, 3250);
  assert.equal(generated.data.item.totalDeductions, 50);
  assert.equal(generated.data.item.netPayroll, 3200);
  assert.equal(generated.data.item.items[0].employeeCode, 'EMP-201');

  const noEmployees = await request('POST', '/payroll/generate', {
    body: {
      period: '2026-05',
      date: '2026-05-15T00:00:00.000Z',
      employeeIds: [inactive.data.item.id],
    },
  });
  assert.equal(noEmployees.status, 400);
});

test('container assignment and arrival actions stay linked to vehicles', async () => {
  const vehicleA = await request('POST', '/vehicles', {
    body: {
      make: 'Honda',
      model: 'Civic',
      year: 2021,
      chassisNumber: 'JTDBR32E720654321',
      purchasePrice: 7000,
      currency: 'USD',
      purchaseDate: '2026-04-01T00:00:00.000Z',
    },
  });
  assert.equal(vehicleA.status, 201);

  const vehicleB = await request('POST', '/vehicles', {
    body: {
      make: 'Nissan',
      model: 'Leaf',
      year: 2022,
      chassisNumber: '1HGBH41JXMN109186',
      purchasePrice: 9000,
      currency: 'USD',
      purchaseDate: '2026-04-01T00:00:00.000Z',
    },
  });
  assert.equal(vehicleB.status, 201);

  const container = await request('POST', '/containers', {
    body: {
      containerNumber: 'TGHU7654321',
      shippingCompany: 'ONE',
      departurePort: 'Yokohama',
      destinationPort: 'Dublin',
      departureDate: '2026-04-05T00:00:00.000Z',
      estimatedArrival: '2026-05-20T00:00:00.000Z',
      containerCost: 1800,
      currency: 'USD',
      vehicleIds: [],
    },
  });
  assert.equal(container.status, 201);

  const assigned = await request('POST', `/containers/${container.data.item.id}/assign`, {
    body: { vehicleIds: [vehicleA.data.item.id, vehicleB.data.item.id] },
  });
  assert.equal(assigned.status, 200);
  assert.deepEqual(
    [...assigned.data.item.vehicleIds].sort(),
    [vehicleA.data.item.id, vehicleB.data.item.id].sort(),
  );

  const vehicles = await request('GET', '/vehicles?limit=500');
  const assignedA = vehicles.data.items.find((item) => item.id === vehicleA.data.item.id);
  const assignedB = vehicles.data.items.find((item) => item.id === vehicleB.data.item.id);
  assert.equal(assignedA.containerNumber, 'TGHU7654321');
  assert.equal(assignedA.status, 'Assigned to Container');
  assert.equal(assignedB.containerNumber, 'TGHU7654321');

  const otherContainer = await request('POST', '/containers', {
    body: {
      containerNumber: 'TGHU7654322',
      shippingCompany: 'ONE',
      departurePort: 'Yokohama',
      destinationPort: 'Dublin',
      departureDate: '2026-04-06T00:00:00.000Z',
      estimatedArrival: '2026-05-21T00:00:00.000Z',
      containerCost: 900,
      currency: 'USD',
      vehicleIds: [],
    },
  });
  assert.equal(otherContainer.status, 201);

  const conflictResponse = await request(
    'POST',
    `/containers/${otherContainer.data.item.id}/assign`,
    { body: { vehicleIds: [vehicleA.data.item.id] } },
  );
  assert.equal(conflictResponse.status, 409);

  const arrived = await request('POST', `/containers/${container.data.item.id}/arrive`, {
    body: { actualArrival: '2026-05-18T10:30:00.000Z' },
  });
  assert.equal(arrived.status, 200);
  assert.equal(arrived.data.item.status, 'Delivered');
  assert.equal(arrived.data.item.actualArrival, '2026-05-18T10:30:00.000Z');

  const removed = await request('DELETE', `/containers/${container.data.item.id}`);
  assert.equal(removed.status, 200);

  const unlinked = await request('GET', `/vehicles/${vehicleA.data.item.id}`);
  assert.equal(unlinked.status, 200);
  assert.equal(unlinked.data.item.containerNumber, '');
  assert.equal(unlinked.data.item.status, 'Purchased');
});

test('notifications can be marked read individually and in bulk', async () => {
  const first = await request('POST', '/notifications', {
    body: { title: 'Payroll due', message: 'Review March payroll.', type: 'payroll' },
  });
  assert.equal(first.status, 201);
  assert.equal(first.data.item.read, false);

  const second = await request('POST', '/notifications', {
    body: { title: 'Container arrived', message: 'Container TGHU7654321 arrived.', type: 'shipment' },
  });
  assert.equal(second.status, 201);

  const readOne = await request('PATCH', `/notifications/${first.data.item.id}/read`);
  assert.equal(readOne.status, 200);
  assert.equal(readOne.data.item.read, true);

  const readAll = await request('POST', '/notifications/read-all');
  assert.equal(readAll.status, 200);
  assert.equal(readAll.data.updated, 1);

  const unread = await request('GET', '/notifications?read=false');
  assert.equal(unread.status, 200);
  assert.equal(unread.data.total, 0);

  const allRead = await request('GET', '/notifications?read=true');
  assert.equal(allRead.data.total, 2);
});

test('soft deletion hides records, supports restore queries and is audited', async () => {
  const created = await request('POST', '/transactions', {
    body: {
      title: 'Soft delete candidate',
      category: 'Other',
      amount: 25,
      currency: 'USD',
      type: 'expense',
    },
  });
  assert.equal(created.status, 201);
  const transactionId = created.data.item.id;

  const deleted = await request('DELETE', `/transactions/${transactionId}`);
  assert.equal(deleted.status, 200);
  assert.ok(deleted.data.item.deletedAt);

  const hidden = await request('GET', '/transactions?search=Soft%20delete%20candidate');
  assert.equal(hidden.status, 200);
  assert.equal(hidden.data.total, 0);

  const visibleIncludingDeleted = await request(
    'GET',
    '/transactions?search=Soft%20delete%20candidate&includeDeleted=true',
  );
  assert.equal(visibleIncludingDeleted.data.total, 1);
  assert.ok(visibleIncludingDeleted.data.items[0].deletedAt);

  const hardDeleted = await request('DELETE', `/transactions/${transactionId}?hard=true`);
  assert.equal(hardDeleted.status, 200);

  const gone = await request('GET', `/transactions/${transactionId}?includeDeleted=true`);
  assert.equal(gone.status, 404);

  const auditLogs = await request(
    'GET',
    `/audit-logs?entityType=transactions&entityId=${transactionId}`,
  );
  assert.equal(auditLogs.status, 200);
  assert.ok(auditLogs.data.total >= 2);
  assert.ok(auditLogs.data.items.some((item) => item.action === 'Deleted'));
});

test('password change, recovery reset and logout invalidate old tokens', async () => {
  const changed = await request('POST', '/auth/change-password', {
    body: { currentPassword: 'Password123', newPassword: 'NewPassword456' },
  });
  assert.equal(changed.status, 200);
  assert.ok(changed.data.token);

  const oldToken = token;
  const rejected = await fetch(`${baseUrl}/api/auth/me`, {
    headers: { authorization: `Bearer ${oldToken}` },
  });
  assert.equal(rejected.status, 401);

  token = changed.data.token;
  const me = await request('GET', '/auth/me');
  assert.equal(me.status, 200);

  const reset = await request('POST', '/auth/reset-password', {
    auth: false,
    body: {
      email: 'owner@example.com',
      recoveryCode,
      newPassword: 'ResetPassword789',
    },
  });
  assert.equal(reset.status, 200);
  assert.ok(reset.data.token);
  assert.notEqual(reset.data.recoveryCode, recoveryCode);

  const login = await request('POST', '/auth/login', {
    auth: false,
    body: { email: 'owner@example.com', password: 'ResetPassword789' },
  });
  assert.equal(login.status, 200);
  token = login.data.token;

  const logout = await request('POST', '/auth/logout');
  assert.equal(logout.status, 200);

  const afterLogout = await request('GET', '/auth/me');
  assert.equal(afterLogout.status, 401);
});
