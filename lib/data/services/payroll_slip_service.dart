import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/formatters.dart';
import '../models/models.dart';

class PayrollSlipService {
  PayrollSlipService._();

  static Future<Uint8List> build({
    required AppState state,
    required PayrollRecord payroll,
    required PayrollItem item,
  }) async {
    final document = pw.Document();
    final currency = payroll.baseCurrency;
    String money(double value) => AppFormatters.currency(value, currency: currency);
    const gold = PdfColor.fromInt(0xFFD4A72C);
    const dark = PdfColor.fromInt(0xFF1A1A1A);
    const muted = PdfColor.fromInt(0xFF6B6B6B);
    const line = PdfColor.fromInt(0xFFE2DED5);

    pw.Widget row(String label, String value, {bool bold = false}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 5),
        child: pw.Row(
          children: [
            pw.Expanded(
              child: pw.Text(
                label,
                style: pw.TextStyle(fontSize: 10, color: muted),
              ),
            ),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: bold ? 12 : 10,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: bold ? gold : dark,
              ),
            ),
          ],
        ),
      );
    }

    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(18),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFF16130C),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    state.settings.businessName.toUpperCase(),
                    style: pw.TextStyle(
                      color: gold,
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    state.settings.tagline,
                    style: const pw.TextStyle(color: PdfColors.grey400, fontSize: 9),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 22),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'SALARY SLIP',
                      style: pw.TextStyle(
                        fontSize: 17,
                        fontWeight: pw.FontWeight.bold,
                        color: dark,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      payroll.period,
                      style: const pw.TextStyle(fontSize: 11, color: muted),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Slip date: ${AppFormatters.date(DateTime.now())}',
                      style: const pw.TextStyle(fontSize: 9, color: muted),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Status: ${payroll.status}',
                      style: const pw.TextStyle(fontSize: 9, color: muted),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: line),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                children: [
                  row('Employee', item.employeeName),
                  row('Employee ID', item.employeeCode),
                  row('Payroll period', '${AppFormatters.date(payroll.periodStart)} – ${AppFormatters.date(payroll.periodEnd)}'),
                  row('Payment method', _paymentMethod(state, item.employeeId)),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Text(
              'EARNINGS',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: dark),
            ),
            pw.Divider(color: line),
            row('Base salary', money(item.baseSalary)),
            row('Allowances', money(item.allowances)),
            row('Bonuses', money(item.bonuses)),
            row('Overtime', money(item.overtime)),
            pw.SizedBox(height: 14),
            pw.Text(
              'DEDUCTIONS',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: dark),
            ),
            pw.Divider(color: line),
            row('Deductions', money(item.deductions)),
            row('Advances', money(item.advances)),
            if (item.otherAdjustments != 0)
              row('Other adjustments', money(item.otherAdjustments)),
            pw.SizedBox(height: 14),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFFFBF7EC),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                children: [
                  row('Net salary', money(item.netSalary), bold: true),
                  row('Paid to date', money(item.paidAmount)),
                  row('Balance', money(item.netSalary - item.paidAmount), bold: true),
                ],
              ),
            ),
            if (item.notes.trim().isNotEmpty) ...[
              pw.SizedBox(height: 14),
              pw.Text(
                'Notes',
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                item.notes,
                style: const pw.TextStyle(fontSize: 9, color: muted),
              ),
            ],
            pw.Spacer(),
            pw.Divider(color: line),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  payroll.approvedAt == null
                      ? 'Payroll approved: pending'
                      : 'Approved ${AppFormatters.date(payroll.approvedAt!)}${payroll.approvedBy == null ? '' : ' by ${payroll.approvedBy}'}',
                  style: const pw.TextStyle(fontSize: 8, color: muted),
                ),
                pw.Text(
                  'Generated offline by Muallim Group',
                  style: const pw.TextStyle(fontSize: 8, color: muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return document.save();
  }

  static String _paymentMethod(AppState state, String employeeId) {
    return state.employees
            .where((e) => e.id == employeeId)
            .firstOrNull
            ?.paymentMethod ??
        '—';
  }
}
