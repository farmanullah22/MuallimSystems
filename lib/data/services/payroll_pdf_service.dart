import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../models/models.dart';

class PayrollExtractionException implements Exception {
  const PayrollExtractionException(this.message);
  final String message;
  @override
  String toString() => message;
}

class PayrollExtraction {
  const PayrollExtraction({
    required this.rows,
    required this.periodLabel,
    required this.periodStart,
    required this.periodEnd,
    required this.rawText,
    required this.fileName,
  });

  final List<PayrollExtractionRow> rows;
  final String periodLabel;
  final DateTime periodStart;
  final DateTime periodEnd;
  final String rawText;
  final String fileName;

  bool get hasRows => rows.isNotEmpty;
}

/// Extracts selectable text from a payroll PDF and matches rows to employees.
///
/// This is a deterministic text extractor, not OCR. Image-only PDFs have no
/// selectable text and are rejected with an explicit message instead of
/// inventing payroll data.
class PayrollPdfService {
  PayrollPdfService._();

  static final _months = <String, int>{
    'january': 1,
    'jan': 1,
    'february': 2,
    'feb': 2,
    'march': 3,
    'mar': 3,
    'april': 4,
    'apr': 4,
    'may': 5,
    'june': 6,
    'jun': 6,
    'july': 7,
    'jul': 7,
    'august': 8,
    'aug': 8,
    'september': 9,
    'sep': 9,
    'sept': 9,
    'october': 10,
    'oct': 10,
    'november': 11,
    'nov': 11,
    'december': 12,
    'dec': 12,
  };

  static PayrollExtraction extract({
    required Uint8List bytes,
    required String fileName,
    required List<Employee> employees,
  }) {
    if (bytes.isEmpty) {
      throw const PayrollExtractionException('The selected PDF is empty.');
    }
    String text;
    try {
      final document = PdfDocument(inputBytes: bytes);
      text = PdfTextExtractor(document).extractText();
      document.dispose();
    } catch (error) {
      throw PayrollExtractionException(
        'The PDF could not be read ($error). It may be encrypted or damaged.',
      );
    }

    final normalized = text.replaceAll('\r', '\n');
    final meaningful = normalized.replaceAll(RegExp(r'[\s\-_,.;:(){}\[\]/\\|]'), '');
    if (meaningful.length < 20) {
      throw const PayrollExtractionException(
        'This PDF has no selectable text. It looks like a scanned/image-only '
        'document, and offline OCR is not available. Upload a text-based PDF '
        'or enter the payroll manually.',
      );
    }

    final lines = normalized
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);

    final rows = <PayrollExtractionRow>[];
    final usedEmployees = <String>{};

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final match = _findEmployee(line, employees);
      if (match == null) continue;
      if (usedEmployees.contains(match.employee.id)) continue;

      var rawLine = line;
      // If the name is in one extracted text cell and the figures in the next,
      // look at the following two lines as well.
      if (_numbersIn(line, match.employee).isEmpty) {
        final next = <String>[];
        for (var offset = 1; offset <= 2 && i + offset < lines.length; offset++) {
          next.add(lines[i + offset]);
          if (_numbersIn(lines[i + offset], match.employee).isNotEmpty) break;
        }
        rawLine = '$line ${next.join(' ')}';
      }
      final numbers = _numbersIn(rawLine, match.employee);
      if (numbers.isEmpty) continue;

      usedEmployees.add(match.employee.id);
      final parsed = _interpretNumbers(numbers);
      rows.add(
        PayrollExtractionRow(
          employeeName: match.employee.name,
          employeeId: match.employee.employeeId,
          employeeRecordId: match.employee.id,
          baseSalary: parsed.base,
          allowances: parsed.allowances,
          bonuses: 0,
          overtime: 0,
          deductions: parsed.deductions,
          advances: 0,
          matched: true,
          uncertain: match.exactId == false || numbers.length < 2 || parsed.uncertain,
          rawText: rawLine.length > 300 ? rawLine.substring(0, 300) : rawLine,
          notes: match.exactId || match.exactName
              ? ''
              : 'Matched by a partial employee name. Please verify.',
        ),
      );
    }

    if (rows.isEmpty) {
      throw const PayrollExtractionException(
        'No employees from your employee list could be matched in this PDF. '
        'Ensure the document contains employee names or employee IDs, or add '
        'the employees before extracting payroll.',
      );
    }

    final period = _detectPeriod(normalized, lines);
    return PayrollExtraction(
      rows: rows,
      periodLabel: period.$1,
      periodStart: period.$2,
      periodEnd: period.$3,
      rawText: normalized,
      fileName: fileName,
    );
  }

  static _EmployeeMatch? _findEmployee(String line, List<Employee> employees) {
    final lower = line.toLowerCase();
    _EmployeeMatch? best;
    for (final employee in employees) {
      final id = employee.employeeId.trim().toLowerCase();
      final name = employee.name.trim().toLowerCase();
      final exactId = id.isNotEmpty && lower.contains(id);
      final exactName = name.isNotEmpty && lower.contains(name);
      var partialName = false;
      if (!exactName && name.contains(' ')) {
        final parts = name.split(RegExp(r'\s+')).where((p) => p.length >= 3).toList();
        if (parts.isNotEmpty && parts.every(lower.contains)) partialName = true;
      }
      if (!exactId && !exactName && !partialName) continue;
      final score = (exactId ? 3 : 0) + (exactName ? 2 : 0) + (partialName ? 1 : 0);
      if (best == null || score > best.score) {
        best = _EmployeeMatch(
          employee: employee,
          score: score,
          exactId: exactId,
          exactName: exactName || partialName,
        );
      }
    }
    return best;
  }

  static List<double> _numbersIn(String line, Employee employee) {
    var cleaned = line;
    final id = employee.employeeId.trim();
    if (id.isNotEmpty) cleaned = cleaned.replaceAll(RegExp(RegExp.escape(id), caseSensitive: false), ' ');
    final matches = RegExp(r'(?<![\w.])[-]?\d[\d,]*(?:\.\d+)?(?![\w.])').allMatches(cleaned);
    final values = <double>[];
    for (final match in matches) {
      final raw = match.group(0) ?? '';
      final value = double.tryParse(raw.replaceAll(',', ''));
      if (value == null) continue;
      // Ignore likely years and page numbers embedded in the row.
      if (value >= 1900 && value <= 2100 && !raw.contains('.')) continue;
      if (value.abs() > 100000000) continue;
      values.add(value);
    }
    return values;
  }

  static _ParsedNumbers _interpretNumbers(List<double> numbers) {
    if (numbers.length == 1) {
      return _ParsedNumbers(base: numbers.first, allowances: 0, deductions: 0, uncertain: true);
    }
    final base = numbers.first;
    final net = numbers.last;
    final middle = numbers.length > 2
        ? numbers.sublist(1, numbers.length - 1).fold<double>(0, (s, v) => s + v)
        : 0.0;
    if (numbers.length == 2) {
      if (net >= base) {
        return _ParsedNumbers(base: base, allowances: net - base, deductions: 0, uncertain: true);
      }
      return _ParsedNumbers(base: base, allowances: 0, deductions: base - net, uncertain: true);
    }
    // [base, allowances..., net] is the most common extracted shape. If the
    // middle columns already include deductions, infer them from the net.
    final impliedDeductions = base + middle - net;
    if (impliedDeductions > 0.01) {
      return _ParsedNumbers(
        base: base,
        allowances: middle,
        deductions: impliedDeductions,
        uncertain: numbers.length == 3,
      );
    }
    // A row like base / allowance / deduction / net: treat the last middle
    // value as the deduction and the rest as allowances.
    if (numbers.length >= 4) {
      final deduction = numbers[numbers.length - 2];
      final allowances = numbers.sublist(1, numbers.length - 2).fold<double>(0, (s, v) => s + v);
      return _ParsedNumbers(
        base: base,
        allowances: allowances.clamp(0, double.infinity).toDouble(),
        deductions: deduction.clamp(0, double.infinity).toDouble(),
        uncertain: false,
      );
    }
    return _ParsedNumbers(base: base, allowances: middle, deductions: 0, uncertain: true);
  }

  static (String, DateTime, DateTime) _detectPeriod(String text, List<String> lines) {
    final lower = text.toLowerCase();
    final explicitRange = RegExp(
      r'(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)[a-z]*\s+(\d{4})',
      caseSensitive: false,
    ).allMatches(lower).toList();
    final now = DateTime.now();
    if (explicitRange.isNotEmpty) {
      final first = explicitRange.first;
      final last = explicitRange.length > 1 ? explicitRange.last : null;
      final firstMonth = _months[first.group(1)!] ?? now.month;
      final firstYear = int.tryParse(first.group(2)!) ?? now.year;
      var endMonth = firstMonth;
      var endYear = firstYear;
      if (last != null) {
        endMonth = _months[last.group(1)!] ?? firstMonth;
        endYear = int.tryParse(last.group(2)!) ?? firstYear;
      }
      final start = DateTime(firstYear, firstMonth, 1);
      final end = DateTime(endYear, endMonth + 1, 0);
      return (
        '${_monthName(firstMonth)} $firstYear'
            '${last == null ? '' : ' – ${_monthName(endMonth)} $endYear'}',
        start,
        end,
      );
    }
    final month = now.month;
    return ('${_monthName(month)} ${now.year}', DateTime(now.year, month, 1), DateTime(now.year, month + 1, 0));
  }

  static String _monthName(int month) => const [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ][month - 1];
}

class _EmployeeMatch {
  const _EmployeeMatch({
    required this.employee,
    required this.score,
    required this.exactId,
    required this.exactName,
  });

  final Employee employee;
  final int score;
  final bool exactId;
  final bool exactName;
}

class _ParsedNumbers {
  const _ParsedNumbers({
    required this.base,
    required this.allowances,
    required this.deductions,
    required this.uncertain,
  });

  final double base;
  final double allowances;
  final double deductions;
  final bool uncertain;
}
