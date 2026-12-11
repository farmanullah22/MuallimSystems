import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/services/payroll_pdf_service.dart';

class PendingPayrollFile {
  const PendingPayrollFile({
    required this.name,
    required this.bytes,
    this.documentId,
  });

  final String name;
  final Uint8List bytes;
  final String? documentId;
}

final pendingPayrollFileProvider = StateProvider<PendingPayrollFile?>((ref) => null);

final extractedPayrollProvider = StateProvider<PayrollExtraction?>((ref) => null);
