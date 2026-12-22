import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:excel/excel.dart' as xls;
import 'package:flutter_test/flutter_test.dart';
import 'package:muallim_group/data/models/auth_models.dart';
import 'package:muallim_group/data/repositories/auth_repository.dart';
import 'package:muallim_group/data/services/session_store.dart';
import 'package:muallim_group/data/services/statement_scanner_service.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'helpers/test_data.dart';

Uint8List _buildSampleExcel() {
  final excel = xls.Excel.createExcel();
  final sheet = excel['January Ledger'];
  sheet.appendRow([
    xls.TextCellValue('Date'),
    xls.TextCellValue('Description'),
    xls.TextCellValue('Category'),
    xls.TextCellValue('Credit'),
    xls.TextCellValue('Debit'),
    xls.TextCellValue('Tax'),
  ]);
  sheet.appendRow([
    xls.TextCellValue('2026-12-01'),
    xls.TextCellValue('Monthly Salary'),
    xls.TextCellValue('Salary'),
    xls.DoubleCellValue(5000),
    xls.DoubleCellValue(0),
    xls.DoubleCellValue(0),
  ]);
  sheet.appendRow([
    xls.TextCellValue('2026-12-03'),
    xls.TextCellValue('Office Supplies'),
    xls.TextCellValue('Office'),
    xls.DoubleCellValue(0),
    xls.DoubleCellValue(250),
    xls.DoubleCellValue(25),
  ]);
  sheet.appendRow([
    xls.TextCellValue('2026-12-05'),
    xls.TextCellValue('Income Tax Payment'),
    xls.TextCellValue('Tax'),
    xls.DoubleCellValue(0),
    xls.DoubleCellValue(400),
    xls.DoubleCellValue(400),
  ]);
  sheet.appendRow([
    xls.TextCellValue('Total'),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    xls.DoubleCellValue(5000),
    xls.DoubleCellValue(650),
    xls.DoubleCellValue(425),
  ]);

  final extraSheet = excel['Travel Expenses'];
  extraSheet.appendRow([
    xls.TextCellValue('Date'),
    xls.TextCellValue('Particulars'),
    xls.TextCellValue('Amount'),
    xls.TextCellValue('Tax'),
  ]);
  extraSheet.appendRow([
    xls.TextCellValue('2026-12-10'),
    xls.TextCellValue('Flight Ticket'),
    xls.DoubleCellValue(350),
    xls.DoubleCellValue(35),
  ]);

  excel.delete('Sheet1');
  return Uint8List.fromList(excel.encode()!);
}

Uint8List _buildSamplePdf() {
  final doc = PdfDocument();
  final page = doc.pages.add();
  final grid = PdfGrid();
  grid.columns.add(count: 5);
  final header = grid.headers.add(1)[0];
  header.cells[0].value = 'Date';
  header.cells[1].value = 'Description';
  header.cells[2].value = 'Category';
  header.cells[3].value = 'Type';
  header.cells[4].value = 'Amount';

  void addRow(List<String> cells) {
    final row = grid.rows.add();
    for (var i = 0; i < cells.length; i++) {
      row.cells[i].value = cells[i];
    }
  }

  addRow(['2026-12-02', 'Consulting Retainer', 'Income', 'Income', '3000.00']);
  addRow(['2026-12-04', 'Apartment Rent', 'Rent', 'Expense', '1200.00']);
  addRow(['2026-12-06', 'Quarterly VAT Tax', 'Tax', 'Expense', '180.00']);

  grid.draw(page: page, bounds: const Rect.fromLTWH(20, 20, 500, 300));
  final bytes = Uint8List.fromList(doc.saveSync());
  doc.dispose();
  return bytes;
}

void main() {
  test('Scans multi-sheet Excel file into tables, totals, tax, and stored document', () async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);

    final uploadedAt = DateTime(2026, 12, 22, 9, 15);
    final bundle = StatementScannerService.scanFile(
      bytes: _buildSampleExcel(),
      fileName: 'personal-december.xlsx',
      defaultCurrency: 'USD',
      uploadedAt: uploadedAt,
    );

    expect(bundle.record.fileName, 'personal-december.xlsx');
    expect(bundle.record.uploadedAt, uploadedAt);
    expect(bundle.record.tables.length, 2);
    expect(bundle.record.totalIncome, 5000);
    expect(bundle.record.totalExpense, 1000); // 250 + 400 + 350 (Total row ignored)
    expect(bundle.record.totalTax, 460); // 25 + 400 + 35
    expect(bundle.document.hasBytes, isTrue);
    expect(bundle.document.date, uploadedAt);

    await harness.notifier.addPersonalStatement(bundle.record, bundle.document);

    expect(harness.current.personalStatements.length, 1);
    expect(harness.current.documents.length, 1);
    expect(harness.current.personalTransactions.length, 4);
  });

  test('Scans PDF table and extracts income, expense, and tax', () {
    final bundle = StatementScannerService.scanFile(
      bytes: _buildSamplePdf(),
      fileName: 'bank-statement.pdf',
      defaultCurrency: 'USD',
    );

    expect(bundle.record.tables, isNotEmpty);
    expect(bundle.record.totalIncome, 3000);
    expect(bundle.record.totalExpense, 1380);
    expect(bundle.record.totalTax, 180);
    expect(bundle.record.items.length, 3);
  });

  test('Scans CSV and safely stores non-tabular files with timestamp', () {
    final csvBytes = Uint8List.fromList(
      utf8.encode(
        'Date,Description,Category,Amount,Tax\n'
        '2026-12-11,Freelance Project Income,Income,+1500.00,0\n'
        '2026-12-12,Groceries,Food,-120.50,10.50\n',
      ),
    );
    final csvBundle = StatementScannerService.scanFile(
      bytes: csvBytes,
      fileName: 'december.csv',
    );

    expect(csvBundle.record.totalIncome, 1500);
    expect(csvBundle.record.totalExpense, 120.50);
    expect(csvBundle.record.totalTax, 10.50);

    final imageBundle = StatementScannerService.scanFile(
      bytes: Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
      fileName: 'receipt.png',
    );
    expect(imageBundle.record.status, 'storedOnly');
    expect(imageBundle.document.hasBytes, isTrue);
  });

  test('AuthRepository persists selected WorkspacePortal across session restore', () async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final sessionStore = MemorySessionStore();
    final authRepo = AuthRepository(
      database: harness.database,
      sessionStore: sessionStore,
    );

    await authRepo.completeSetup(
      name: 'Farman',
      email: 'owner@example.com',
      password: 'Password123',
    );

    final signedIn = await authRepo.signIn(
      password: 'Password123',
      portal: WorkspacePortal.trading,
    );
    expect(signedIn.isAuthenticated, isTrue);
    expect(signedIn.activePortal, WorkspacePortal.trading);

    final restored = await authRepo.restore();
    expect(restored.isAuthenticated, isTrue);
    expect(restored.activePortal, WorkspacePortal.trading);
  });

  test('Scans real Invoice Feb 2026 TPF.pdf with exact EUR, VAT, Subtotal, and Grand Total', () async {
    final file = File(r'C:\Users\Developer\Downloads\Invoice Feb 2026 TPF.pdf');
    if (!file.existsSync()) return;

    final bytes = await file.readAsBytes();
    final bundle = StatementScannerService.scanFile(
      bytes: bytes,
      fileName: 'Invoice Feb 2026 TPF.pdf',
    );

    final r = bundle.record;
    // ignore: avoid_print
    print('=== REAL PDF SCAN OUTPUT ===');
    // ignore: avoid_print
    print('Currency: ${r.currency}, Income: ${r.totalIncome}, Expense: ${r.totalExpense}, Tax: ${r.totalTax}, Subtotal: ${r.subtotalAmount}');
    // ignore: avoid_print
    print('Tables (${r.tables.length}):');
    for (final t in r.tables) {
      // ignore: avoid_print
      print('  [${t.name}] headers=${t.headers} rows=${t.rows}');
    }
    // ignore: avoid_print
    print('Checks: ${r.calculationChecks}');
    for (final item in r.items) {
      // ignore: avoid_print
      print('  Item: ${item.type.name} | ${item.title} | date=${item.date.toIso8601String()} | amount=${item.amount} | tax=${item.taxAmount} | cur=${item.currency}');
    }

    expect(r.currency, 'EUR');
    expect(r.subtotalAmount, 10450.0);
    expect(r.totalTax, 2402.46);
    expect(r.totalIncome, 12852.46);
    expect(r.tables, isNotEmpty);
    expect(r.calculationChecks, isNotEmpty);

    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.notifier.addPersonalStatement(r, bundle.document);
    expect(harness.current.personalStatements.length, 1);
    expect(harness.current.personalTransactions.first.currency, 'EUR');
    await harness.notifier.clearPersonalData();
    expect(harness.current.personalStatements, isEmpty);
    expect(harness.current.personalTransactions, isEmpty);
    expect(harness.current.documents, isEmpty);
  });
}
