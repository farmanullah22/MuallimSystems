import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../data/services/document_service.dart';

/// Shared option lists and formatting helpers for the trading module.
const List<String> kTradingCurrencies = ['USD', 'EUR', 'GBP', 'JPY', 'PKR'];

const List<String> kVehicleStatuses = [
  'Purchased',
  'Assigned to Container',
  'At Warehouse',
  'At Japan Port',
  'In Transit',
  'Arrived in Ireland',
  'Customs Clearance',
  'Delivered',
  'Sold',
];

const List<String> kContainerStatuses = [
  'At Japan Port',
  'In Transit',
  'Ireland Port',
  'Customs Clearance',
  'Delivered',
];

const List<String> kVehicleExpenseCategories = [
  'Purchase Price',
  'Auction Fees',
  'Japan Transportation',
  'Export Fees',
  'Shipping Cost',
  'Customs',
  'Clearance',
  'Ireland Transportation',
  'Other Expenses',
];

const List<String> kPaymentMethods = [
  'Cash',
  'Bank Transfer',
  'Credit/Debit Card',
  'Other',
];

const List<String> kSalePaymentStatuses = ['Paid', 'Partially Paid', 'Unpaid'];

/// Formats a numeric value for a text field without locale separators so it can
/// always be parsed back with [double.tryParse].
String inputAmount(double value) {
  if (value == value.roundToDouble() && value.abs() < 1e15) {
    return value.toStringAsFixed(0);
  }
  return value.toStringAsFixed(2);
}

/// Reads a money value from user input. Empty input keeps any existing value
/// instead of silently becoming zero.
double parseAmountInput(String text, {double fallback = 0}) {
  final cleaned = text.trim().replaceAll(',', '');
  if (cleaned.isEmpty) return fallback;
  return double.tryParse(cleaned) ?? fallback;
}

/// Optional money validator: empty is fine, but anything typed must be a valid
/// amount of zero or more.
String? optionalAmountValidator(String? value) {
  final cleaned = (value ?? '').trim().replaceAll(',', '');
  if (cleaned.isEmpty) return null;
  final parsed = double.tryParse(cleaned);
  if (parsed == null) return 'Enter a valid amount';
  if (parsed < 0) return 'Amount cannot be negative';
  return null;
}

String? requiredAmountValidator(String? value) {
  final cleaned = (value ?? '').trim().replaceAll(',', '');
  if (cleaned.isEmpty) return 'Amount is required';
  final parsed = double.tryParse(cleaned);
  if (parsed == null) return 'Enter a valid amount';
  if (parsed <= 0) return 'Amount must be greater than 0';
  return null;
}

AppDocument? documentById(List<AppDocument> documents, String? id) {
  if (id == null || id.isEmpty) return null;
  return documents.where((document) => document.id == id).firstOrNull;
}

String fileExtensionOf(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return 'file';
  return name.substring(dot + 1).toLowerCase();
}

String mimeTypeForExtension(String extension) {
  return switch (extension.toLowerCase()) {
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    'txt' => 'text/plain',
    'csv' => 'text/csv',
    'doc' => 'application/msword',
    'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls' => 'application/vnd.ms-excel',
    'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    _ => 'application/octet-stream',
  };
}

/// Builds a persisted [AppDocument] from picked bytes, linked to a trading
/// entity. Callers must await `notifier.addDocument` themselves.
AppDocument buildLinkedDocument({
  required String name,
  required List<int> bytes,
  required String category,
  required String entityType,
  required String entityId,
  String? existingId,
}) {
  final extension = fileExtensionOf(name);
  return AppDocument(
    id: existingId ?? const Uuid().v4(),
    name: name,
    extension: extension,
    mimeType: mimeTypeForExtension(extension),
    sizeBytes: bytes.length,
    category: category,
    date: DateTime.now(),
    linkedEntityType: entityType,
    linkedEntityId: entityId,
    bytesBase64: base64Encode(bytes),
  );
}

void showTradingError(BuildContext context, Object error) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(error.toString())),
  );
}

double containerProgress(String status) {
  return switch (status) {
    'At Japan Port' => 0.15,
    'In Transit' => 0.45,
    'Ireland Port' => 0.7,
    'Customs Clearance' => 0.85,
    'Delivered' => 1.0,
    _ => 0.1,
  };
}

int containerStepIndex(String status) {
  final index = kContainerStatuses.indexOf(status);
  return index < 0 ? 0 : index;
}

/// Photo widget that prefers the uploaded [AppDocument] bytes and falls back to
/// the legacy network [Vehicle.imageUrl].
class VehiclePhoto extends StatelessWidget {
  const VehiclePhoto({
    super.key,
    required this.vehicle,
    required this.documents,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 16,
    this.iconSize = 34,
  });

  final Vehicle vehicle;
  final List<AppDocument> documents;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final document = documentById(documents, vehicle.photoDocumentId);
    final bytes = document == null ? null : DocumentService.bytesOf(document);

    Widget fallback() {
      if (vehicle.imageUrl != null && vehicle.imageUrl!.isNotEmpty) {
        return Image.network(
          vehicle.imageUrl!,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _placeholder(),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return _placeholder();
          },
        );
      }
      return _placeholder();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: bytes != null && (document?.isImage ?? false)
            ? Image.memory(bytes, fit: fit, width: width, height: height)
            : fallback(),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.elevatedCard,
      child: Center(
        child: Icon(
          Icons.directions_car_rounded,
          size: iconSize,
          color: AppColors.mutedText,
        ),
      ),
    );
  }
}
