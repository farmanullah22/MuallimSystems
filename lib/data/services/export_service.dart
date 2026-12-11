import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/file_saver.dart';
import '../../core/utils/formatters.dart';
import '../mock/app_state.dart';
import '../models/models.dart';
import 'financial_calculator.dart';

class ExportService {
  ExportService._();

  static Future<bool> saveBytes(
    BuildContext context,
    String fileName,
    Uint8List bytes,
  ) async {
    try {
      final saved = await saveBytesToDevice(fileName: fileName, bytes: bytes);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(saved ? 'Saved $fileName.' : 'Export cancelled.'),
          ),
        );
      }
      return saved;
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save the export: $error')),
        );
      }
      return false;
    }
  }

  static String _csvCell(Object? value) {
    final text = value?.toString() ?? '';
    if (text.contains(',') || text.contains('"') || text.contains('\n')) {
      return '"${text.replaceAll('"', '""')}"';
    }
    return text;
  }

  static Uint8List _csv(List<List<Object?>> rows) {
    final text = rows.map((row) => row.map(_csvCell).join(',')).join('\r\n');
    return Uint8List.fromList([...'\uFEFF'.codeUnits, ...text.codeUnits]);
  }

  static Future<bool> exportTransactionsCsv(
    BuildContext context,
    AppState state, {
    bool company = false,
  }) async {
    final currency = state.settings.baseCurrency;
    final list = company ? state.companyTransactions : state.personalTransactions;
    final rows = <List<Object?>>[
      ['Date', 'Title', 'Type', 'Category', 'Currency', 'Amount', 'Base Currency', 'Base Amount', 'Payment Method', 'Description'],
      for (final tx in list)
        [
          AppFormatters.date(tx.date),
          tx.title,
          tx.type.name,
          tx.category,
          tx.currency,
          tx.amount.toStringAsFixed(2),
          currency,
          FinancialCalculator.transaction(state, tx).toStringAsFixed(2),
          tx.paymentMethod,
          tx.description,
        ],
    ];
    final name = '${company ? 'company' : 'personal'}_transactions_${_stamp()}.csv';
    return saveBytes(context, name, _csv(rows));
  }

  static Future<bool> exportAllExcel(BuildContext context, AppState state) async {
    final currency = state.settings.baseCurrency;
    final excel = Excel.createExcel();

    Sheet sheet(String name) {
      final existing = excel.sheets[name];
      if (existing != null) return existing;
      return excel[name];
    }

    final txSheet = sheet('Transactions');
    txSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Scope'),
      TextCellValue('Title'),
      TextCellValue('Type'),
      TextCellValue('Category'),
      TextCellValue('Currency'),
      TextCellValue('Amount'),
      TextCellValue('Base ($currency)'),
      TextCellValue('Payment Method'),
      TextCellValue('Description'),
    ]);
    for (final entry in [
      ('Personal', state.personalTransactions),
      ('Company', state.companyTransactions),
    ]) {
      for (final tx in entry.$2) {
        txSheet.appendRow([
          TextCellValue(AppFormatters.date(tx.date)),
          TextCellValue(entry.$1),
          TextCellValue(tx.title),
          TextCellValue(tx.type.name),
          TextCellValue(tx.category),
          TextCellValue(tx.currency),
          DoubleCellValue(tx.amount),
          DoubleCellValue(FinancialCalculator.transaction(state, tx)),
          TextCellValue(tx.paymentMethod),
          TextCellValue(tx.description),
        ]);
      }
    }

    final employeeSheet = sheet('Employees');
    employeeSheet.appendRow([
      TextCellValue('Employee ID'),
      TextCellValue('Name'),
      TextCellValue('Designation'),
      TextCellValue('Department'),
      TextCellValue('Status'),
      TextCellValue('Base Salary'),
      TextCellValue('Allowances'),
      TextCellValue('Deductions'),
      TextCellValue('Net Salary'),
      TextCellValue('Phone'),
      TextCellValue('Email'),
    ]);
    for (final e in state.employees) {
      employeeSheet.appendRow([
        TextCellValue(e.employeeId),
        TextCellValue(e.name),
        TextCellValue(e.designation),
        TextCellValue(e.department),
        TextCellValue(e.status),
        DoubleCellValue(e.baseSalary),
        DoubleCellValue(e.allowances),
        DoubleCellValue(e.deductions),
        DoubleCellValue(e.netSalary),
        TextCellValue(e.phone),
        TextCellValue(e.email),
      ]);
    }

    final payrollSheet = sheet('Payroll');
    payrollSheet.appendRow([
      TextCellValue('Period'),
      TextCellValue('Status'),
      TextCellValue('Employees'),
      TextCellValue('Gross'),
      TextCellValue('Deductions'),
      TextCellValue('Net'),
      TextCellValue('Paid'),
      TextCellValue('Base ($currency)'),
      TextCellValue('Approved By'),
      TextCellValue('Approved At'),
    ]);
    for (final p in state.payrollRecords) {
      payrollSheet.appendRow([
        TextCellValue(p.period),
        TextCellValue(p.status),
        IntCellValue(p.totalEmployees),
        DoubleCellValue(p.grossSalary),
        DoubleCellValue(p.totalDeductions),
        DoubleCellValue(p.netPayroll),
        DoubleCellValue(p.paidAmount),
        DoubleCellValue(FinancialCalculator.payroll(state, p)),
        TextCellValue(p.approvedBy ?? ''),
        TextCellValue(p.approvedAt == null ? '' : AppFormatters.date(p.approvedAt!)),
      ]);
    }

    final vehicleSheet = sheet('Vehicles');
    vehicleSheet.appendRow([
      TextCellValue('Vehicle'),
      TextCellValue('Chassis'),
      TextCellValue('Status'),
      TextCellValue('Currency'),
      TextCellValue('Total Cost'),
      TextCellValue('Selling Price'),
      TextCellValue('Profit'),
      TextCellValue('Base Cost ($currency)'),
      TextCellValue('Base Sale ($currency)'),
      TextCellValue('Container'),
    ]);
    for (final v in state.vehicles) {
      vehicleSheet.appendRow([
        TextCellValue(v.title),
        TextCellValue(v.chassisNumber),
        TextCellValue(v.status),
        TextCellValue(v.currency),
        DoubleCellValue(v.totalCost),
        if (v.sellingPrice != null) DoubleCellValue(v.sellingPrice!) else TextCellValue(''),
        if (v.profit != null) DoubleCellValue(v.profit!) else TextCellValue(''),
        DoubleCellValue(FinancialCalculator.vehicleCost(state, v)),
        DoubleCellValue(FinancialCalculator.vehicleSale(state, v)),
        TextCellValue(v.containerNumber),
      ]);
    }

    final containerSheet = sheet('Containers');
    containerSheet.appendRow([
      TextCellValue('Container'),
      TextCellValue('Shipping Company'),
      TextCellValue('Departure Port'),
      TextCellValue('Destination Port'),
      TextCellValue('Departure'),
      TextCellValue('ETA'),
      TextCellValue('Status'),
      TextCellValue('Vehicles'),
      TextCellValue('Cost'),
      TextCellValue('Currency'),
      TextCellValue('Base ($currency)'),
    ]);
    for (final c in state.containers) {
      containerSheet.appendRow([
        TextCellValue(c.containerNumber),
        TextCellValue(c.shippingCompany),
        TextCellValue(c.departurePort),
        TextCellValue(c.destinationPort),
        TextCellValue(AppFormatters.date(c.departureDate)),
        TextCellValue(AppFormatters.date(c.estimatedArrival)),
        TextCellValue(c.status),
        IntCellValue(c.vehicleIds.length),
        DoubleCellValue(c.containerCost),
        TextCellValue(c.currency),
        DoubleCellValue(FinancialCalculator.containerCost(state, c)),
      ]);
    }

    final budgets = sheet('Budgets');
    budgets.appendRow([
      TextCellValue('Budget'),
      TextCellValue('Category'),
      TextCellValue('Period'),
      TextCellValue('Start'),
      TextCellValue('End'),
      TextCellValue('Amount'),
      TextCellValue('Currency'),
      TextCellValue('Base ($currency)'),
    ]);
    for (final b in state.budgets) {
      budgets.appendRow([
        TextCellValue(b.name),
        TextCellValue(b.category),
        TextCellValue(b.periodType),
        TextCellValue(AppFormatters.date(b.startDate)),
        TextCellValue(AppFormatters.date(b.endDate)),
        DoubleCellValue(b.amount),
        TextCellValue(b.currency),
        DoubleCellValue(FinancialCalculator.budget(state, b)),
      ]);
    }

    final encoded = excel.encode();
    if (encoded == null) {
      throw const AppDataException('The Excel workbook could not be generated.');
    }
    return saveBytes(
      context,
      'muallim_group_export_${_stamp()}.xlsx',
      Uint8List.fromList(encoded),
    );
  }

  static Future<bool> exportReportPdf(
    BuildContext context,
    AppState state, {
    required String title,
    required List<(String, List<(String, String)>)> sections,
  }) async {
    final document = pw.Document();
    final currency = state.settings.baseCurrency;
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  state.settings.businessName,
                  style: pw.TextStyle(fontSize: 23, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  title,
                  style: const pw.TextStyle(fontSize: 15, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'Generated ${AppFormatters.date(DateTime.now())} • Base currency $currency',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                ),
              ],
            ),
          ),
          for (final section in sections) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              section.$1,
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(color: PdfColors.grey400),
            pw.TableHelper.fromTextArray(
              headers: const ['Metric', 'Value'],
              data: section.$2.map((row) => [row.$1, row.$2]).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 10),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              cellAlignment: pw.Alignment.centerLeft,
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            ),
          ],
        ],
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Muallim Group • Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ),
      ),
    );
    final bytes = await document.save();
    if (!context.mounted) return false;
    return saveBytes(
      context,
      'muallim_group_${title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}_${_stamp()}.pdf',
      bytes,
    );
  }

  static String _stamp() {
    final now = DateTime.now();
    return '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
  }
}
