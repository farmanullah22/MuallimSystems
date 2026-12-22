import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart' as xls;
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';

class StatementScanBundle {
  const StatementScanBundle({
    required this.record,
    required this.document,
  });

  final PersonalStatementRecord record;
  final AppDocument document;
}

/// Scans uploaded personal finance files (PDF, Excel, CSV/TSV/TXT, JSON, or
/// other files) into structured tables, calculation checks, and categorized
/// transactions while preserving original bytes and upload timestamp.
class StatementScannerService {
  StatementScannerService._();

  static const _uuid = Uuid();

  static final _taxKeywordRegex = RegExp(
    r'\b(tax|vat|gst|hst|pst|withholding|wht|income\s*tax|sales\s*tax|irs|fbr|duty|excise|levy|cess)\b',
    caseSensitive: false,
  );

  static final _incomeKeywordRegex = RegExp(
    r'\b(salary|payroll|wage|income|credit|deposit|received|receipt|dividend|interest|refund|reimbursement|bonus|commission|revenue|freelance|consulting|client\s*payment|rental\s*income|cr)\b',
    caseSensitive: false,
  );

  static final _summaryRowRegex = RegExp(
    r'^(total|grand\s*total|sub\s*-?\s*total|vat|tax|gst|net\s*(total|balance|income|expense)?|opening\s*balance|closing\s*balance|balance\s*(forward|b/f|c/f)|summary)\b',
    caseSensitive: false,
  );

  static final _months = <String, int>{
    'jan': 1,
    'january': 1,
    'feb': 2,
    'february': 2,
    'mar': 3,
    'march': 3,
    'apr': 4,
    'april': 4,
    'may': 5,
    'jun': 6,
    'june': 6,
    'jul': 7,
    'july': 7,
    'aug': 8,
    'august': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'oct': 10,
    'october': 10,
    'nov': 11,
    'november': 11,
    'dec': 12,
    'december': 12,
  };

  static String _normalizeLabel(String s) {
    final compact = s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
    return compact;
  }

  static bool _isSummaryLabel(String label) {
    final trimmed = label.trim();
    if (_summaryRowRegex.hasMatch(trimmed)) return true;
    final compact = _normalizeLabel(trimmed);
    return compact == 'total' ||
        compact == 'grandtotal' ||
        compact == 'subtotal' ||
        compact == 'vat' ||
        compact == 'tax' ||
        compact == 'gst' ||
        compact == 'nettotal' ||
        compact == 'netbalance' ||
        compact == 'openingbalance' ||
        compact == 'closingbalance' ||
        compact == 'summary';
  }

  static String _cleanPdfCellText(String raw) {
    var s = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    // Fix common PDF kerning splits inside single words/headers.
    const replacements = <String, String>{
      'It em': 'Item',
      'V A T': 'VAT',
      'Rat e': 'Rate',
      'T otal': 'Total',
      'Subt otal': 'Subtotal',
      'Dat e': 'Date',
      'Am ount': 'Amount',
      'Qu antity': 'Quantity',
      'Desc ription': 'Description',
    };
    replacements.forEach((k, v) {
      s = s.replaceAll(k, v);
    });
    return s;
  }

  static double _round2(double v) => (v * 100).round() / 100.0;

  static StatementScanBundle scanFile({
    required Uint8List bytes,
    required String fileName,
    String defaultCurrency = 'USD',
    DateTime? uploadedAt,
  }) {
    final now = uploadedAt ?? DateTime.now();
    final ext = _extensionOf(fileName);
    final docId = _uuid.v4();
    final statementId = _uuid.v4();
    final mime = _mimeTypeFor(ext);

    final document = AppDocument(
      id: docId,
      name: fileName,
      extension: ext,
      mimeType: mime,
      sizeBytes: bytes.length,
      category: 'Personal Documents',
      date: now,
      linkedEntityType: 'personalStatement',
      linkedEntityId: statementId,
      bytesBase64: base64Encode(bytes),
      notes: 'Uploaded to Personal Dashboard on ${now.toIso8601String()}',
      createdAt: now,
    );

    if (bytes.isEmpty) {
      return StatementScanBundle(
        document: document,
        record: PersonalStatementRecord(
          id: statementId,
          documentId: docId,
          fileName: fileName,
          extension: ext,
          mimeType: mime,
          sizeBytes: 0,
          uploadedAt: now,
          currency: defaultCurrency,
          status: 'storedOnly',
          statusNote: 'The uploaded file is empty (0 bytes) and was stored without table rows.',
        ),
      );
    }

    try {
      var rawText = '';
      List<_RawTable> rawTables;
      if (ext == 'xlsx' || ext == 'xls') {
        rawTables = _extractExcelTables(bytes);
      } else if (ext == 'pdf') {
        final pdfResult = _extractPdfContent(bytes);
        rawText = pdfResult.rawText;
        rawTables = pdfResult.tables;
      } else if (ext == 'csv' || ext == 'tsv' || ext == 'txt' || ext == 'log') {
        rawText = utf8.decode(bytes, allowMalformed: true);
        rawTables = _extractDelimitedTables(bytes, ext);
      } else if (ext == 'json') {
        rawText = utf8.decode(bytes, allowMalformed: true);
        rawTables = _extractJsonTables(bytes);
      } else {
        rawTables = const <_RawTable>[];
      }

      if (rawTables.isEmpty) {
        final isSupported = const ['xlsx', 'xls', 'pdf', 'csv', 'tsv', 'txt', 'json'].contains(ext);
        return StatementScanBundle(
          document: document,
          record: PersonalStatementRecord(
            id: statementId,
            documentId: docId,
            fileName: fileName,
            extension: ext,
            mimeType: mime,
            sizeBytes: bytes.length,
            uploadedAt: now,
            currency: defaultCurrency,
            status: 'storedOnly',
            statusNote: isSupported
                ? 'File stored with upload timestamp. No selectable table rows were detected (for example, a scanned image-only PDF).'
                : 'File stored in Personal Vault with upload timestamp. Automatic table extraction supports PDF, Excel (.xlsx/.xls), CSV/TSV, TXT, and JSON.',
          ),
        );
      }

      final meta = _DocumentMetadata.parse(
        rawText: rawText,
        defaultCurrency: defaultCurrency,
        fallbackDate: now,
      );

      final parsedTables = <ScannedTable>[];
      final parsedItems = <ScannedTransactionItem>[];
      final calculationChecks = <String>[];
      var detectedCurrency = meta.currency ?? defaultCurrency;
      var lineSubtotalSum = 0.0;

      for (final raw in rawTables) {
        final parsed = _parseRawTable(
          raw,
          fallbackDate: meta.documentDate ?? now,
          defaultCurrency: detectedCurrency,
          isIssuedInvoice: meta.isIssuedInvoice,
          invoiceDetailsHint: meta.invoiceTitleHint,
        );
        parsedTables.add(parsed.table);
        parsedItems.addAll(parsed.items);
        calculationChecks.addAll(parsed.calculationChecks);
        lineSubtotalSum += parsed.lineSubtotal;
        if (parsed.detectedCurrency != null) {
          detectedCurrency = parsed.detectedCurrency!;
        }
      }

      // If this is an invoice with Subtotal + VAT = Grand Total below the table,
      // reconcile the line item tax/total and record explicit calculation checks.
      var subtotalAmount = lineSubtotalSum > 0 ? lineSubtotalSum : (meta.subtotal ?? 0);
      if (meta.hasInvoiceTotals) {
        final statedSub = meta.subtotal ?? lineSubtotalSum;
        final statedVat = meta.vatAmount ?? 0;
        final statedTotal = meta.grandTotal ?? (statedSub + statedVat);
        subtotalAmount = statedSub;

        if (parsedItems.length == 1) {
          final item = parsedItems.first;
          final effectiveTax = statedVat > 0 ? statedVat : item.taxAmount;
          final grossAmount = statedTotal > 0 ? statedTotal : (item.amount + effectiveTax);
          parsedItems[0] = ScannedTransactionItem(
            id: item.id,
            title: meta.invoiceTitleHint != null && meta.invoiceTitleHint!.isNotEmpty
                ? '${item.title} (${meta.invoiceTitleHint})'
                : item.title,
            category: meta.isIssuedInvoice ? 'Business Income' : item.category,
            amount: grossAmount,
            taxAmount: effectiveTax,
            isTax: item.isTax,
            type: meta.isIssuedInvoice ? TransactionType.income : item.type,
            date: meta.documentDate ?? item.date,
            paymentMethod: meta.hasBankDetails ? 'Bank Transfer' : item.paymentMethod,
            currency: detectedCurrency,
            notes: 'Subtotal ${_round2(statedSub).toStringAsFixed(2)} + VAT ${_round2(effectiveTax).toStringAsFixed(2)} = ${_round2(grossAmount).toStringAsFixed(2)}',
            tableName: item.tableName,
            rowNumber: item.rowNumber,
          );
        }

        if (statedSub > 0) {
          calculationChecks.add('Invoice Subtotal: ${_fmtNum(statedSub)} $detectedCurrency');
        }
        if (statedVat > 0) {
          final computedPct = statedSub > 0 ? _round2((statedVat / statedSub) * 100) : 0.0;
          calculationChecks.add(
            'VAT / Tax: ${_fmtNum(statedVat)} $detectedCurrency (~$computedPct% of subtotal)',
          );
        }
        if (statedTotal > 0) {
          final expected = _round2(statedSub + statedVat);
          final diff = (expected - statedTotal).abs();
          final checkTag = diff <= 0.02
              ? 'Verified (${_fmtNum(statedSub)} + ${_fmtNum(statedVat)} = ${_fmtNum(statedTotal)})'
              : 'Mismatch vs Subtotal+VAT (${_fmtNum(expected)} vs ${_fmtNum(statedTotal)})';
          calculationChecks.add('Grand Total: ${_fmtNum(statedTotal)} $detectedCurrency · $checkTag');
        }
      }

      var totalIncome = 0.0;
      var totalExpense = 0.0;
      var totalTax = 0.0;
      for (final item in parsedItems) {
        if (item.type == TransactionType.income) {
          totalIncome += item.amount;
        } else {
          totalExpense += item.amount;
        }
        totalTax += item.taxAmount;
      }

      if (meta.vatAmount != null && meta.vatAmount! > 0 && totalTax == 0) {
        totalTax = meta.vatAmount!;
      }

      final status = parsedItems.isNotEmpty
          ? 'scanned'
          : (parsedTables.isNotEmpty ? 'partial' : 'storedOnly');
      final statusNote = parsedItems.isNotEmpty
          ? 'Scanned ${parsedTables.length} table(s) and extracted ${parsedItems.length} financial row(s).'
          : 'Extracted ${parsedTables.length} table(s), but no monetary transaction rows matched.';

      return StatementScanBundle(
        document: document,
        record: PersonalStatementRecord(
          id: statementId,
          documentId: docId,
          fileName: fileName,
          extension: ext,
          mimeType: mime,
          sizeBytes: bytes.length,
          uploadedAt: now,
          currency: detectedCurrency,
          status: status,
          statusNote: statusNote,
          totalIncome: _round2(totalIncome),
          totalExpense: _round2(totalExpense),
          totalTax: _round2(totalTax),
          subtotalAmount: _round2(subtotalAmount),
          calculationChecks: calculationChecks.toSet().toList(growable: false),
          tables: parsedTables,
          items: parsedItems,
        ),
      );
    } catch (error) {
      return StatementScanBundle(
        document: document,
        record: PersonalStatementRecord(
          id: statementId,
          documentId: docId,
          fileName: fileName,
          extension: ext,
          mimeType: mime,
          sizeBytes: bytes.length,
          uploadedAt: now,
          currency: defaultCurrency,
          status: 'storedOnly',
          statusNote: 'Stored in Personal Vault, but table scan hit an issue: $error',
        ),
      );
    }
  }

  static String _fmtNum(double v) => v.toStringAsFixed(2);

  // -------------------------------------------------------------------------
  // Format Extractors
  // -------------------------------------------------------------------------

  static List<_RawTable> _extractExcelTables(Uint8List bytes) {
    final workbook = xls.Excel.decodeBytes(bytes);
    final tables = <_RawTable>[];

    for (final entry in workbook.tables.entries) {
      final rows = <List<String>>[];
      for (final row in entry.value.rows) {
        final values = row.map((cell) => _excelCellToString(cell?.value)).toList();
        while (values.isNotEmpty && values.last.isEmpty) {
          values.removeLast();
        }
        if (values.any((v) => v.isNotEmpty)) {
          rows.add(values);
        }
      }
      if (rows.isEmpty) continue;
      final width = rows.fold<int>(0, (max, r) => r.length > max ? r.length : max);
      final normalizedRows = rows
          .map((r) => [...r, for (var i = r.length; i < width; i++) ''])
          .toList(growable: false);
      tables.add(_RawTable(name: entry.key, rows: normalizedRows));
    }
    return tables;
  }

  static String _excelCellToString(xls.CellValue? value) {
    if (value == null) return '';
    return switch (value) {
      xls.TextCellValue(:final value) => _textSpanToString(value).trim(),
      xls.IntCellValue(:final value) => value.toString(),
      xls.DoubleCellValue(:final value) =>
        value == value.truncateToDouble() ? value.toInt().toString() : value.toString(),
      xls.BoolCellValue(:final value) => value ? 'true' : 'false',
      xls.DateCellValue(:final year, :final month, :final day) =>
        '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}',
      xls.DateTimeCellValue(:final year, :final month, :final day) =>
        '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}',
      xls.TimeCellValue(:final hour, :final minute) =>
        '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
      xls.FormulaCellValue(:final formula) => formula.trim(),
    };
  }

  static String _textSpanToString(xls.TextSpan span) {
    final buffer = StringBuffer();
    if (span.text != null) buffer.write(span.text);
    if (span.children != null) {
      for (final child in span.children!) {
        buffer.write(_textSpanToString(child));
      }
    }
    return buffer.toString();
  }

  static ({String rawText, List<_RawTable> tables}) _extractPdfContent(Uint8List bytes) {
    final document = PdfDocument(inputBytes: bytes);
    try {
      final extractor = PdfTextExtractor(document);
      final rawText = extractor.extractText();
      final lines = extractor.extractTextLines();
      if (lines.isEmpty) {
        return (rawText: rawText, tables: _extractTextFallbackTables(rawText));
      }

      final tables = <_RawTable>[];
      final byPage = <int, List<TextLine>>{};
      for (final line in lines) {
        byPage.putIfAbsent(line.pageIndex, () => []).add(line);
      }

      final pageKeys = byPage.keys.toList()..sort();
      for (final pageIndex in pageKeys) {
        final pageLines = byPage[pageIndex]!
          ..sort((a, b) {
            final dy = a.bounds.top - b.bounds.top;
            if (dy.abs() > 4.5) return dy.compareTo(0);
            return a.bounds.left.compareTo(b.bounds.left);
          });

        final clusteredRows = <List<_PdfCellSpan>>[];
        for (final line in pageLines) {
          final spans = _spansFromPdfLine(line);
          if (spans.isEmpty) continue;
          final y = line.bounds.top;
          if (clusteredRows.isEmpty ||
              (y - clusteredRows.last.first.top).abs() > 5.5) {
            clusteredRows.add(spans);
          } else {
            clusteredRows.last.addAll(spans);
          }
        }

        final rowCells = <List<String>>[];
        for (final row in clusteredRows) {
          row.sort((a, b) => a.left.compareTo(b.left));
          final merged = <String>[];
          double? lastRight;
          for (final span in row) {
            if (merged.isEmpty) {
              merged.add(span.text);
              lastRight = span.right;
            } else if ((span.left - (lastRight ?? span.left)) < 4.5) {
              merged[merged.length - 1] = '${merged.last} ${span.text}'.trim();
              if (span.right > (lastRight ?? 0)) lastRight = span.right;
            } else {
              merged.add(span.text);
              lastRight = span.right;
            }
          }
          final cleanedRow = merged.map(_cleanPdfCellText).toList();
          if (cleanedRow.any((c) => c.trim().isNotEmpty)) {
            rowCells.add(cleanedRow);
          }
        }

        if (rowCells.isEmpty) continue;

        // Collect financial tables. Ignore isolated 2-column metadata pairs
        // unless they belong to a real table with >= 3 columns or >= 2 data rows.
        var block = <List<String>>[];
        var tableIndex = 1;
        for (final row in rowCells) {
          if (row.length >= 2) {
            if (block.isNotEmpty && _looksLikeHeaderRow(row) && block.length > 1) {
              if (_isMeaningfulPdfBlock(block)) {
                tables.add(_normalizeRawTable('Page ${pageIndex + 1} · Table ${tableIndex++}', block));
              }
              block = [row];
            } else if (block.isNotEmpty &&
                block.first.length >= 4 &&
                row.length == 2 &&
                _isSummaryLabel(row.first)) {
              // Keep subtotal/VAT/total summary block separate from the main line-item table.
              if (_isMeaningfulPdfBlock(block)) {
                tables.add(_normalizeRawTable('Page ${pageIndex + 1} · Table ${tableIndex++}', block));
              }
              block = [
                ['Summary Item', 'Value'],
                row,
              ];
            } else {
              block.add(row);
            }
          } else if (block.length > 1 &&
              row.length == 1 &&
              _parseMoney(row.first) == null &&
              _parseDate(row.first) == null &&
              !_looksLikeHeaderRow(row)) {
            final prev = block.last;
            final descIndex = prev.length > 1 ? 1 : 0;
            prev[descIndex] = '${prev[descIndex]} ${row.first}'.trim();
          } else if (block.length >= 2) {
            if (_isMeaningfulPdfBlock(block)) {
              tables.add(_normalizeRawTable('Page ${pageIndex + 1} · Table ${tableIndex++}', block));
            }
            block = [];
          } else {
            block = [];
          }
        }
        if (block.isNotEmpty && _isMeaningfulPdfBlock(block)) {
          tables.add(_normalizeRawTable('Page ${pageIndex + 1} · Table $tableIndex', block));
        }
      }

      if (tables.isEmpty || tables.every((t) => t.rows.every((r) => r.length <= 1))) {
        final fallback = _extractTextFallbackTables(rawText);
        if (fallback.isNotEmpty) return (rawText: rawText, tables: fallback);
      }
      return (rawText: rawText, tables: tables);
    } finally {
      document.dispose();
    }
  }

  static bool _isMeaningfulPdfBlock(List<List<String>> block) {
    if (block.length < 2) return false;
    final hasHeader = _findHeaderRowIndex(block) >= 0;
    final hasMoney = block.any((r) => r.any((c) => _parseMoney(c) != null));
    if (hasHeader && hasMoney) return true;
    final isSummaryBlock = block.first.length == 2 &&
        block.first[0] == 'Summary Item' &&
        hasMoney;
    if (isSummaryBlock) return true;
    return block.length >= 2 && block.first.length >= 3 && hasMoney;
  }

  static List<_PdfCellSpan> _spansFromPdfLine(TextLine line) {
    if (line.wordCollection.isEmpty) {
      final clean = line.text.trim();
      if (clean.isEmpty) return const [];
      return [
        _PdfCellSpan(
          text: clean,
          left: line.bounds.left,
          right: line.bounds.right,
          top: line.bounds.top,
        ),
      ];
    }

    final words = [...line.wordCollection]
      ..sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
    final spans = <_PdfCellSpan>[];
    for (final word in words) {
      final text = word.text.trim();
      if (text.isEmpty) continue;
      if (spans.isEmpty) {
        spans.add(_PdfCellSpan(
          text: text,
          left: word.bounds.left,
          right: word.bounds.right,
          top: word.bounds.top,
        ));
      } else {
        final prev = spans.last;
        final gap = word.bounds.left - prev.right;
        if (gap < 4.5) {
          spans[spans.length - 1] = _PdfCellSpan(
            text: '${prev.text} $text',
            left: prev.left,
            right: word.bounds.right > prev.right ? word.bounds.right : prev.right,
            top: prev.top,
          );
        } else {
          spans.add(_PdfCellSpan(
            text: text,
            left: word.bounds.left,
            right: word.bounds.right,
            top: word.bounds.top,
          ));
        }
      }
    }
    return spans;
  }

  static List<_RawTable> _extractTextFallbackTables(String text) {
    final lines = text
        .replaceAll('\r', '\n')
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList(growable: false);
    if (lines.isEmpty) return const [];

    final rows = <List<String>>[];
    for (final line in lines) {
      if (line.contains('\t')) {
        rows.add(line.split('\t').map((e) => e.trim()).toList());
      } else if (line.contains('|')) {
        final cells = line.split('|').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        if (cells.isNotEmpty) rows.add(cells);
      } else if (RegExp(r'\s{2,}').hasMatch(line)) {
        rows.add(line.split(RegExp(r'\s{2,}')).map((e) => e.trim()).toList());
      } else {
        final match = RegExp(r'^(.+?)\s+([+-]?(?:[\$€£¥]|USD|EUR|PKR|GBP)?\s*[\d,]+(?:\.\d{1,2})?)$')
            .firstMatch(line);
        if (match != null) {
          rows.add([match.group(1)!.trim(), match.group(2)!.trim()]);
        }
      }
    }
    if (rows.isEmpty) return const [];
    return [_normalizeRawTable('Extracted Table', rows)];
  }

  static List<_RawTable> _extractDelimitedTables(Uint8List bytes, String ext) {
    final text = utf8.decode(bytes, allowMalformed: true).replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return const [];

    if (ext == 'txt' && lines.every((l) => !l.contains(',') && !l.contains('\t') && !l.contains(';'))) {
      return _extractTextFallbackTables(text);
    }

    final delimiter = ext == 'tsv' ? '\t' : _detectDelimiter(lines.take(8).toList());
    final rows = <List<String>>[];
    for (final line in lines) {
      final parsed = _splitDelimitedLine(line, delimiter);
      if (parsed.any((c) => c.isNotEmpty)) {
        rows.add(parsed);
      }
    }
    if (rows.isEmpty) return const [];
    return [_normalizeRawTable('${ext.toUpperCase()} Table', rows)];
  }

  static List<_RawTable> _extractJsonTables(Uint8List bytes) {
    final text = utf8.decode(bytes, allowMalformed: true);
    final decoded = jsonDecode(text);
    final tables = <_RawTable>[];

    void addListOfMaps(String name, List<dynamic> list) {
      final maps = list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      if (maps.isEmpty) return;
      final keys = <String>{};
      for (final m in maps) {
        keys.addAll(m.keys);
      }
      final headers = keys.toList();
      final rows = <List<String>>[
        headers,
        for (final m in maps) headers.map((k) => m[k]?.toString() ?? '').toList(),
      ];
      tables.add(_RawTable(name: name, rows: rows));
    }

    if (decoded is List) {
      addListOfMaps('JSON Table', decoded);
    } else if (decoded is Map) {
      for (final entry in decoded.entries) {
        if (entry.value is List) {
          addListOfMaps(entry.key.toString(), entry.value as List);
        }
      }
    }
    return tables;
  }

  static _RawTable _normalizeRawTable(String name, List<List<String>> rows) {
    final width = rows.fold<int>(0, (max, r) => r.length > max ? r.length : max);
    final padded = rows
        .map((r) => [...r, for (var i = r.length; i < width; i++) ''])
        .toList(growable: false);
    return _RawTable(name: name, rows: padded);
  }

  static String _detectDelimiter(List<String> sample) {
    const candidates = [',', '\t', ';', '|'];
    var best = ',';
    var bestScore = -1;
    for (final d in candidates) {
      final counts = sample.map((l) => d.allMatches(l).length).where((c) => c > 0).toList();
      if (counts.isEmpty) continue;
      final score = counts.fold<int>(0, (s, c) => s + c);
      if (score > bestScore) {
        bestScore = score;
        best = d;
      }
    }
    return best;
  }

  static List<String> _splitDelimitedLine(String line, String delimiter) {
    final cells = <String>[];
    final current = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          current.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (ch == delimiter && !inQuotes) {
        cells.add(current.toString().trim());
        current.clear();
      } else {
        current.write(ch);
      }
    }
    cells.add(current.toString().trim());
    return cells;
  }

  // -------------------------------------------------------------------------
  // Table-to-Transaction Classification
  // -------------------------------------------------------------------------

  static _ParsedTableResult _parseRawTable(
    _RawTable raw, {
    required DateTime fallbackDate,
    required String defaultCurrency,
    required bool isIssuedInvoice,
    String? invoiceDetailsHint,
  }) {
    final headerIdx = _findHeaderRowIndex(raw.rows);
    final headers = headerIdx >= 0
        ? raw.rows[headerIdx].asMap().entries.map((e) {
            final text = e.value.trim();
            return text.isEmpty ? 'Column ${e.key + 1}' : text;
          }).toList(growable: false)
        : List<String>.generate(
            raw.rows.first.length,
            (i) => 'Column ${i + 1}',
          );
    final dataRows = headerIdx >= 0
        ? raw.rows.sublist(headerIdx + 1)
        : raw.rows;

    final cols = _ColumnMap.detect(headers);
    final items = <ScannedTransactionItem>[];
    final checks = <String>[];
    String? detectedCurrency;
    var lineSubtotal = 0.0;

    for (var i = 0; i < dataRows.length; i++) {
      final row = dataRows[i];
      if (row.every((c) => c.trim().isEmpty)) continue;

      final firstText = row.firstWhere((c) => c.trim().isNotEmpty, orElse: () => '').trim();
      final titleCell = cols.title != null && cols.title! < row.length
          ? row[cols.title!].trim()
          : '';
      final categoryCell = cols.category != null && cols.category! < row.length
          ? row[cols.category!].trim()
          : '';
      final checkLabel = titleCell.isNotEmpty ? titleCell : firstText;
      if (_isSummaryLabel(checkLabel) || _isSummaryLabel(firstText)) {
        continue;
      }

      final dateVal = cols.date != null && cols.date! < row.length
          ? _parseDate(row[cols.date!])
          : _findDateInRow(row);

      final rowCurrency = cols.currency != null && cols.currency! < row.length
          ? _normalizeCurrencyCode(row[cols.currency!])
          : null;
      if (rowCurrency != null) detectedCurrency ??= rowCurrency;

      final taxCell = cols.tax != null && cols.tax! < row.length ? row[cols.tax!] : '';
      final explicitTax = _parseMoney(taxCell);
      if (explicitTax != null && explicitTax.currency != null) {
        detectedCurrency ??= explicitTax.currency;
      }
      var taxAmount = (explicitTax?.amount ?? 0).abs();

      final taxPctCell =
          cols.taxPercent != null && cols.taxPercent! < row.length ? row[cols.taxPercent!] : '';
      final taxPercent = _parsePlainNumber(taxPctCell);

      final qtyCell = cols.qty != null && cols.qty! < row.length ? row[cols.qty!] : '';
      final qty = _parsePlainNumber(qtyCell);
      final rateCell = cols.rate != null && cols.rate! < row.length ? row[cols.rate!] : '';
      final rate = _parsePlainNumber(rateCell);

      final incomeCell = cols.income != null && cols.income! < row.length ? row[cols.income!] : '';
      final expenseCell = cols.expense != null && cols.expense! < row.length ? row[cols.expense!] : '';
      final amountCell = cols.amount != null && cols.amount! < row.length ? row[cols.amount!] : '';
      final typeCell = cols.type != null && cols.type! < row.length ? row[cols.type!].trim() : '';
      final methodCell = cols.method != null && cols.method! < row.length ? row[cols.method!].trim() : '';

      final incomeMoney = _parseMoney(incomeCell);
      final expenseMoney = _parseMoney(expenseCell);
      final amountMoney = _parseMoney(amountCell);

      for (final m in [incomeMoney, expenseMoney, amountMoney]) {
        if (m?.currency != null) detectedCurrency ??= m!.currency;
      }

      final detailParts = <String>[
        if (titleCell.isNotEmpty) titleCell,
        if (cols.details != null &&
            cols.details! < row.length &&
            row[cols.details!].trim().isNotEmpty)
          row[cols.details!].trim(),
      ];
      final resolvedTitle = detailParts.isNotEmpty
          ? detailParts.join(' · ')
          : _resolveTitle(
              titleCell: titleCell,
              categoryCell: categoryCell,
              row: row,
              cols: cols,
              fallbackIndex: i + 1,
            );
      final resolvedCategory = _resolveCategory(
        categoryCell: categoryCell,
        title: resolvedTitle,
      );
      final isTaxRow = _taxKeywordRegex.hasMatch(resolvedTitle) ||
          _taxKeywordRegex.hasMatch(categoryCell);

      // Case 1: Separate credit / debit columns.
      if (cols.income != null || cols.expense != null) {
        final inc = (incomeMoney?.amount ?? 0).abs();
        final exp = (expenseMoney?.amount ?? 0).abs();

        if (inc > 0) {
          items.add(
            ScannedTransactionItem(
              id: _uuid.v4(),
              title: resolvedTitle,
              category: resolvedCategory == 'Other' ? 'Income' : resolvedCategory,
              amount: inc,
              taxAmount: exp == 0 ? taxAmount : 0,
              isTax: false,
              type: TransactionType.income,
              date: dateVal ?? fallbackDate,
              paymentMethod: methodCell.isEmpty ? 'Bank' : methodCell,
              currency: rowCurrency ?? incomeMoney?.currency ?? defaultCurrency,
              tableName: raw.name,
              rowNumber: i + 1,
            ),
          );
        }
        if (exp > 0) {
          items.add(
            ScannedTransactionItem(
              id: _uuid.v4(),
              title: resolvedTitle,
              category: isTaxRow ? 'Tax' : resolvedCategory,
              amount: exp,
              taxAmount: isTaxRow ? (taxAmount > 0 ? taxAmount : exp) : taxAmount,
              isTax: isTaxRow,
              type: TransactionType.expense,
              date: dateVal ?? fallbackDate,
              paymentMethod: methodCell.isEmpty ? 'Bank' : methodCell,
              currency: rowCurrency ?? expenseMoney?.currency ?? defaultCurrency,
              tableName: raw.name,
              rowNumber: i + 1,
            ),
          );
        }
        if (inc == 0 && exp == 0 && taxAmount > 0) {
          items.add(
            ScannedTransactionItem(
              id: _uuid.v4(),
              title: resolvedTitle,
              category: 'Tax',
              amount: taxAmount,
              taxAmount: taxAmount,
              isTax: true,
              type: TransactionType.expense,
              date: dateVal ?? fallbackDate,
              paymentMethod: methodCell.isEmpty ? 'Bank' : methodCell,
              currency: rowCurrency ?? explicitTax?.currency ?? defaultCurrency,
              tableName: raw.name,
              rowNumber: i + 1,
            ),
          );
        }
        continue;
      }

      // Case 2: Single amount column or fallback rightmost numeric cell.
      final fallbackMoney = amountMoney ?? _findAmountInRow(row, cols);
      if (fallbackMoney == null || fallbackMoney.amount == 0) {
        if (taxAmount > 0) {
          items.add(
            ScannedTransactionItem(
              id: _uuid.v4(),
              title: resolvedTitle,
              category: 'Tax',
              amount: taxAmount,
              taxAmount: taxAmount,
              isTax: true,
              type: TransactionType.expense,
              date: dateVal ?? fallbackDate,
              paymentMethod: methodCell.isEmpty ? 'Bank' : methodCell,
              currency: rowCurrency ?? explicitTax?.currency ?? defaultCurrency,
              tableName: raw.name,
              rowNumber: i + 1,
            ),
          );
        }
        continue;
      }

      final absAmount = fallbackMoney.amount.abs();
      lineSubtotal += absAmount;

      // Verify Qty × Rate when present.
      if (qty != null && rate != null && qty > 0 && rate > 0) {
        final expectedLine = _round2(qty * rate);
        final diff = (expectedLine - absAmount).abs();
        checks.add(
          'Line ${i + 1}: ${_fmtNum(qty)} × ${_fmtNum(rate)} = ${_fmtNum(expectedLine)}'
          '${diff <= 0.02 ? ' (matches row total ${_fmtNum(absAmount)})' : ' (row total shows ${_fmtNum(absAmount)})'}',
        );
      }

      // Compute monetary tax from taxPercent if no explicit monetary tax column.
      if (taxAmount == 0 && taxPercent != null && taxPercent > 0) {
        taxAmount = _round2(absAmount * (taxPercent / 100.0));
        checks.add(
          'Line ${i + 1} VAT ($taxPercent%): ${_fmtNum(absAmount)} × $taxPercent% = ${_fmtNum(taxAmount)}',
        );
      }

      final type = isIssuedInvoice && typeCell.isEmpty
          ? TransactionType.income
          : _classifyType(
              typeCell: typeCell,
              money: fallbackMoney,
              title: resolvedTitle,
              category: categoryCell,
              isTax: isTaxRow,
            );
      final effectiveTax = isTaxRow ? (taxAmount > 0 ? taxAmount : absAmount) : taxAmount;

      items.add(
        ScannedTransactionItem(
          id: _uuid.v4(),
          title: resolvedTitle,
          category: isTaxRow
              ? 'Tax'
              : (type == TransactionType.income && resolvedCategory == 'Other'
                  ? 'Income'
                  : resolvedCategory),
          amount: absAmount,
          taxAmount: effectiveTax,
          isTax: isTaxRow,
          type: type,
          date: dateVal ?? fallbackDate,
          paymentMethod: methodCell.isEmpty ? 'Bank' : methodCell,
          currency: rowCurrency ?? fallbackMoney.currency ?? defaultCurrency,
          notes: invoiceDetailsHint ?? '',
          tableName: raw.name,
          rowNumber: i + 1,
        ),
      );
    }

    return _ParsedTableResult(
      table: ScannedTable(name: raw.name, headers: headers, rows: dataRows),
      items: items,
      detectedCurrency: detectedCurrency,
      lineSubtotal: lineSubtotal,
      calculationChecks: checks,
    );
  }

  static int _findHeaderRowIndex(List<List<String>> rows) {
    final limit = rows.length < 10 ? rows.length : 10;
    var bestIdx = -1;
    var bestScore = 0;
    for (var i = 0; i < limit; i++) {
      final row = rows[i];
      var score = 0;
      for (final cell in row) {
        final trimmed = cell.trim();
        final lower = trimmed.toLowerCase();
        if (lower.isEmpty) continue;
        if (_parseDate(trimmed) != null || _parseMoney(trimmed) != null) {
          score -= 3;
        } else if (_ColumnMap.matchesAnyHeader(lower)) {
          score += 2;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestIdx = i;
      }
    }
    if (bestScore >= 2) return bestIdx;
    if (rows.length > 1 && _looksLikeHeaderRow(rows.first)) return 0;
    return -1;
  }

  static bool _looksLikeHeaderRow(List<String> row) {
    var headerHits = 0;
    var nonNumeric = 0;
    var nonEmpty = 0;
    for (final cell in row) {
      final c = cell.trim();
      if (c.isEmpty) continue;
      nonEmpty++;
      if (_parseMoney(c) != null || _parseDate(c) != null) {
        return false;
      }
      if (_ColumnMap.matchesAnyHeader(c.toLowerCase())) headerHits++;
      nonNumeric++;
    }
    return headerHits >= 2 || (nonEmpty >= 2 && nonNumeric == nonEmpty);
  }

  static TransactionType _classifyType({
    required String typeCell,
    required _ParsedMoney money,
    required String title,
    required String category,
    required bool isTax,
  }) {
    final t = typeCell.toLowerCase();
    if (t.contains('income') || t.contains('credit') || t == 'cr' || t.contains('deposit') || t.contains('inflow')) {
      return TransactionType.income;
    }
    if (t.contains('expense') || t.contains('debit') || t == 'dr' || t.contains('withdraw') || t.contains('outflow')) {
      return TransactionType.expense;
    }
    if (money.isCredit) return TransactionType.income;
    if (money.isDebit || money.amount < 0) return TransactionType.expense;
    if (isTax) return TransactionType.expense;
    if (_incomeKeywordRegex.hasMatch(title) || _incomeKeywordRegex.hasMatch(category)) {
      return TransactionType.income;
    }
    return TransactionType.expense;
  }

  static String _resolveTitle({
    required String titleCell,
    required String categoryCell,
    required List<String> row,
    required _ColumnMap cols,
    required int fallbackIndex,
  }) {
    if (titleCell.isNotEmpty) return titleCell;
    for (var i = 0; i < row.length; i++) {
      if (i == cols.date ||
          i == cols.amount ||
          i == cols.income ||
          i == cols.expense ||
          i == cols.tax ||
          i == cols.taxPercent ||
          i == cols.qty ||
          i == cols.rate ||
          i == cols.currency) {
        continue;
      }
      final cell = row[i].trim();
      if (cell.isNotEmpty && _parseMoney(cell) == null && _parseDate(cell) == null) {
        return cell;
      }
    }
    if (categoryCell.isNotEmpty) return categoryCell;
    return 'Statement Entry #$fallbackIndex';
  }

  static String _resolveCategory({required String categoryCell, required String title}) {
    if (categoryCell.isNotEmpty) return categoryCell;
    final lower = title.toLowerCase();
    if (_taxKeywordRegex.hasMatch(lower)) return 'Tax';
    if (lower.contains('salary') || lower.contains('payroll') || lower.contains('timesheet')) return 'Salary';
    if (lower.contains('rent') || lower.contains('lease')) return 'Rent';
    if (lower.contains('electric') || lower.contains('water') || lower.contains('internet') || lower.contains('utility')) {
      return 'Utilities';
    }
    if (lower.contains('uber') || lower.contains('fuel') || lower.contains('flight') || lower.contains('travel')) {
      return 'Travel';
    }
    if (lower.contains('food') || lower.contains('grocery') || lower.contains('restaurant') || lower.contains('coffee')) {
      return 'Food';
    }
    if (lower.contains('office') || lower.contains('software') || lower.contains('cloud')) return 'Office';
    return 'Other';
  }

  static _ParsedMoney? _findAmountInRow(List<String> row, _ColumnMap cols) {
    for (var i = row.length - 1; i >= 0; i--) {
      if (i == cols.date || i == cols.tax || i == cols.taxPercent || i == cols.qty || i == cols.rate) {
        continue;
      }
      final money = _parseMoney(row[i]);
      if (money != null && money.amount != 0) return money;
    }
    return null;
  }

  static DateTime? _findDateInRow(List<String> row) {
    for (final cell in row) {
      final parsed = _parseDate(cell);
      if (parsed != null) return parsed;
    }
    return null;
  }

  static double? _parsePlainNumber(String raw) {
    final cleaned = raw.trim().replaceAll('%', '').replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  static _ParsedMoney? _parseMoney(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (_parseDate(trimmed) != null) return null;

    var work = trimmed;
    var negative = false;
    var isCredit = false;
    var isDebit = false;

    if (work.startsWith('(') && work.endsWith(')')) {
      negative = true;
      work = work.substring(1, work.length - 1).trim();
    }
    final upper = work.toUpperCase();
    if (upper.endsWith('CR')) {
      isCredit = true;
      work = work.substring(0, work.length - 2).trim();
    } else if (upper.endsWith('DR')) {
      isDebit = true;
      work = work.substring(0, work.length - 2).trim();
    }

    String? currency;
    if (work.contains('\$')) currency = 'USD';
    if (work.contains('€')) currency = 'EUR';
    if (work.contains('£')) currency = 'GBP';
    if (work.contains('¥')) currency = 'JPY';
    for (final code in const ['USD', 'EUR', 'GBP', 'PKR', 'JPY', 'AED', 'SAR']) {
      if (RegExp('\\b$code\\b', caseSensitive: false).hasMatch(work)) {
        currency = code;
        break;
      }
    }

    if (work.startsWith('-')) {
      negative = true;
      work = work.substring(1).trim();
    } else if (work.startsWith('+')) {
      work = work.substring(1).trim();
    }

    final cleaned = work.replaceAll(RegExp(r'[^0-9.,]'), '');
    if (cleaned.isEmpty || !RegExp(r'\d').hasMatch(cleaned)) return null;

    String normalized;
    if (cleaned.contains(',') && cleaned.contains('.')) {
      normalized = cleaned.replaceAll(',', '');
    } else if (cleaned.contains(',') && RegExp(r',\d{2}$').hasMatch(cleaned)) {
      normalized = cleaned.replaceAll(',', '.');
    } else {
      normalized = cleaned.replaceAll(',', '');
    }

    final value = double.tryParse(normalized);
    if (value == null) return null;
    return _ParsedMoney(
      amount: negative ? -value : value,
      currency: currency,
      isCredit: isCredit,
      isDebit: isDebit,
    );
  }

  static DateTime? _parseDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;

    final iso = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})').firstMatch(s);
    if (iso != null) {
      final y = int.parse(iso.group(1)!);
      final m = int.parse(iso.group(2)!);
      final d = int.parse(iso.group(3)!);
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) return DateTime(y, m, d);
    }

    final dmy = RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{2,4})$').firstMatch(s);
    if (dmy != null) {
      final a = int.parse(dmy.group(1)!);
      final b = int.parse(dmy.group(2)!);
      var y = int.parse(dmy.group(3)!);
      if (y < 100) y += 2000;
      if (b >= 1 && b <= 12 && a >= 1 && a <= 31) return DateTime(y, b, a);
      if (a >= 1 && a <= 12 && b >= 1 && b <= 31) return DateTime(y, a, b);
    }

    final named = RegExp(r'^(\d{1,2})[\s-]+([A-Za-z]+)[\s,-]+(\d{4})$').firstMatch(s);
    if (named != null) {
      final d = int.parse(named.group(1)!);
      final m = _months[named.group(2)!.toLowerCase()];
      final y = int.parse(named.group(3)!);
      if (m != null && d >= 1 && d <= 31) return DateTime(y, m, d);
    }

    return DateTime.tryParse(s);
  }

  static String? _normalizeCurrencyCode(String raw) {
    final cleaned = raw.trim().toUpperCase();
    if (RegExp(r'^[A-Z]{3}$').hasMatch(cleaned)) return cleaned;
    return null;
  }

  static String _extensionOf(String name) {
    final idx = name.lastIndexOf('.');
    if (idx < 0 || idx == name.length - 1) return 'file';
    return name.substring(idx + 1).toLowerCase();
  }

  static String _mimeTypeFor(String ext) {
    return switch (ext) {
      'pdf' => 'application/pdf',
      'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'xls' => 'application/vnd.ms-excel',
      'csv' => 'text/csv',
      'tsv' => 'text/tab-separated-values',
      'txt' => 'text/plain',
      'json' => 'application/json',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => 'application/octet-stream',
    };
  }
}

class _DocumentMetadata {
  const _DocumentMetadata({
    this.currency,
    this.documentDate,
    this.subtotal,
    this.vatAmount,
    this.grandTotal,
    this.isIssuedInvoice = false,
    this.hasBankDetails = false,
    this.invoiceTitleHint,
  });

  final String? currency;
  final DateTime? documentDate;
  final double? subtotal;
  final double? vatAmount;
  final double? grandTotal;
  final bool isIssuedInvoice;
  final bool hasBankDetails;
  final String? invoiceTitleHint;

  bool get hasInvoiceTotals =>
      (subtotal != null && subtotal! > 0) ||
      (vatAmount != null && vatAmount! > 0) ||
      (grandTotal != null && grandTotal! > 0);

  factory _DocumentMetadata.parse({
    required String rawText,
    required String defaultCurrency,
    required DateTime fallbackDate,
  }) {
    if (rawText.trim().isEmpty) return const _DocumentMetadata();

    final normalized = rawText.replaceAll('\r', '\n');

    String? currency;
    if (normalized.contains('€')) {
      currency = 'EUR';
    } else if (normalized.contains('£')) {
      currency = 'GBP';
    } else if (normalized.contains('¥')) {
      currency = 'JPY';
    } else if (normalized.contains('\$')) {
      currency = 'USD';
    } else {
      for (final code in const ['EUR', 'USD', 'GBP', 'PKR', 'JPY', 'AED', 'SAR']) {
        if (RegExp('\\b$code\\b', caseSensitive: false).hasMatch(normalized)) {
          currency = code;
          break;
        }
      }
    }

    DateTime? docDate;
    final dateMatch = RegExp(
      r'\b(?:INVOICE\s+)?DATE\s*[:#]?\s*(\d{4}[-/]\d{1,2}[-/]\d{1,2}|\d{1,2}[-/]\d{1,2}[-/]\d{2,4})',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (dateMatch != null) {
      docDate = StatementScannerService._parseDate(dateMatch.group(1)!);
    }

    double? extractSummary(RegExp pattern) {
      final matches = pattern.allMatches(normalized).toList();
      if (matches.isEmpty) return null;
      final parsed = StatementScannerService._parseMoney(matches.last.group(1)!);
      return parsed?.amount.abs();
    }

    final subtotal = extractSummary(
      RegExp(r'\bSub\s*t\s*otal\s*[:\s]*([€£\$¥]?\s*[\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
    );
    final vatAmount = extractSummary(
      RegExp(r'\b(?:V\s*A\s*T|Tax|GST)\s+([€£\$¥]?\s*[\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
    );
    final grandTotal = extractSummary(
      RegExp(r'(?:^|\n)\s*T\s*otal\s*[:\s]*([€£\$¥]?\s*[\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
    );

    final hasInvoice = RegExp(r'\bINVOICE\b', caseSensitive: false).hasMatch(normalized);
    final hasInvoiceTo = RegExp(r'\bINVOICE\s+TO\b', caseSensitive: false).hasMatch(normalized);
    final hasBank = RegExp(r'\b(Bank\s+Details|IBAN|BIC)\b', caseSensitive: false).hasMatch(normalized);
    final mentionsMuallim = RegExp(r'\bmua?llim\b', caseSensitive: false).hasMatch(normalized);
    final invoiceToMuallim = RegExp(
      r'INVOICE\s+TO[\s\S]{0,120}\bmua?llim\b',
      caseSensitive: false,
    ).hasMatch(normalized);

    final isIssuedInvoice = hasInvoice &&
        hasInvoiceTo &&
        !invoiceToMuallim &&
        (mentionsMuallim || hasBank);

    final detailsMatch = RegExp(
      r'INVOICE\s+DETAILS\s*[:\-]\s*([^\r\n]+)',
      caseSensitive: false,
    ).firstMatch(normalized);

    return _DocumentMetadata(
      currency: currency,
      documentDate: docDate,
      subtotal: subtotal,
      vatAmount: vatAmount,
      grandTotal: grandTotal,
      isIssuedInvoice: isIssuedInvoice,
      hasBankDetails: hasBank,
      invoiceTitleHint: detailsMatch?.group(1)?.trim(),
    );
  }
}

class _RawTable {
  const _RawTable({required this.name, required this.rows});
  final String name;
  final List<List<String>> rows;
}

class _ParsedTableResult {
  const _ParsedTableResult({
    required this.table,
    required this.items,
    this.detectedCurrency,
    this.lineSubtotal = 0,
    this.calculationChecks = const [],
  });

  final ScannedTable table;
  final List<ScannedTransactionItem> items;
  final String? detectedCurrency;
  final double lineSubtotal;
  final List<String> calculationChecks;
}

class _PdfCellSpan {
  const _PdfCellSpan({
    required this.text,
    required this.left,
    required this.right,
    required this.top,
  });

  final String text;
  final double left;
  final double right;
  final double top;
}

class _ParsedMoney {
  const _ParsedMoney({
    required this.amount,
    this.currency,
    this.isCredit = false,
    this.isDebit = false,
  });

  final double amount;
  final String? currency;
  final bool isCredit;
  final bool isDebit;
}

class _ColumnMap {
  const _ColumnMap({
    this.date,
    this.title,
    this.details,
    this.category,
    this.qty,
    this.rate,
    this.income,
    this.expense,
    this.tax,
    this.taxPercent,
    this.amount,
    this.type,
    this.method,
    this.currency,
  });

  final int? date;
  final int? title;
  final int? details;
  final int? category;
  final int? qty;
  final int? rate;
  final int? income;
  final int? expense;
  final int? tax;
  final int? taxPercent;
  final int? amount;
  final int? type;
  final int? method;
  final int? currency;

  static bool matchesAnyHeader(String lower) {
    return _isDate(lower) ||
        _isTitle(lower) ||
        _isDetails(lower) ||
        _isCategory(lower) ||
        _isQty(lower) ||
        _isRate(lower) ||
        _isIncome(lower) ||
        _isExpense(lower) ||
        _isTaxPercent(lower) ||
        _isTax(lower) ||
        _isAmount(lower) ||
        _isType(lower) ||
        _isMethod(lower) ||
        _isCurrency(lower);
  }

  static bool _isDate(String s) =>
      s.contains('date') || s == 'time' || s == 'dt' || s.contains('posted');
  static bool _isTitle(String s) =>
      s.contains('desc') ||
      s.contains('title') ||
      s.contains('particular') ||
      s.contains('narrat') ||
      s.contains('merchant') ||
      s.contains('payee') ||
      s.contains('item') ||
      s.contains('memo') ||
      s == 'name';
  static bool _isDetails(String s) => s.contains('detail');
  static bool _isCategory(String s) =>
      s.contains('category') || s.contains('group') || s == 'head' || s == 'class';
  static bool _isQty(String s) =>
      s == 'qty' || s.contains('quantity') || s == 'hours' || s == 'hrs' || s == 'units';
  static bool _isRate(String s) =>
      s == 'rate' || s.contains('unit price') || s == 'price' || s.contains('unit cost');
  static bool _isIncome(String s) =>
      s.contains('credit') ||
      s.contains('deposit') ||
      s.contains('income') ||
      s.contains('inflow') ||
      s == 'cr';
  static bool _isExpense(String s) =>
      s.contains('debit') ||
      s.contains('withdraw') ||
      s.contains('expense') ||
      s.contains('outflow') ||
      s.contains('spent') ||
      s == 'dr';
  static bool _isTaxPercent(String s) =>
      (s.contains('tax') || s.contains('vat') || s.contains('gst') || s.contains('duty')) &&
      (s.contains('%') || s.contains('rate') || s.contains('pct'));
  static bool _isTax(String s) =>
      (s.contains('tax') || s.contains('vat') || s.contains('gst') || s.contains('duty')) &&
      !s.contains('%') &&
      !s.contains('rate') &&
      !s.contains('pct');
  static bool _isAmount(String s) =>
      s.contains('amount') ||
      s.contains('total') ||
      s == 'value' ||
      s == 'net' ||
      s == 'gross' ||
      s == 'sum';
  static bool _isType(String s) =>
      s == 'type' || s.contains('dr/cr') || s.contains('d/c') || s == 'direction';
  static bool _isMethod(String s) =>
      s.contains('method') || s.contains('payment') || s == 'mode' || s == 'channel';
  static bool _isCurrency(String s) => s == 'currency' || s == 'ccy' || s == 'curr';

  factory _ColumnMap.detect(List<String> headers) {
    int? date, title, details, category, qty, rate, income, expense, tax, taxPercent, amount, type, method, currency;
    for (var i = 0; i < headers.length; i++) {
      final h = headers[i].trim().toLowerCase();
      if (h.isEmpty) continue;
      if (date == null && _isDate(h)) {
        date = i;
      } else if (taxPercent == null && _isTaxPercent(h)) {
        taxPercent = i;
      } else if (tax == null && _isTax(h)) {
        tax = i;
      } else if (qty == null && _isQty(h)) {
        qty = i;
      } else if (rate == null && _isRate(h)) {
        rate = i;
      } else if (income == null && _isIncome(h)) {
        income = i;
      } else if (expense == null && _isExpense(h)) {
        expense = i;
      } else if (amount == null && _isAmount(h)) {
        amount = i;
      } else if (category == null && _isCategory(h)) {
        category = i;
      } else if (type == null && _isType(h)) {
        type = i;
      } else if (method == null && _isMethod(h)) {
        method = i;
      } else if (currency == null && _isCurrency(h)) {
        currency = i;
      } else if (title == null && _isTitle(h)) {
        title = i;
      } else if (details == null && _isDetails(h)) {
        details = i;
      }
    }
    return _ColumnMap(
      date: date,
      title: title,
      details: details,
      category: category,
      qty: qty,
      rate: rate,
      income: income,
      expense: expense,
      tax: tax,
      taxPercent: taxPercent,
      amount: amount,
      type: type,
      method: method,
      currency: currency,
    );
  }
}
