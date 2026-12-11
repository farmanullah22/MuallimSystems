import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/file_saver.dart';
import '../models/models.dart';

class DocumentService {
  DocumentService._();

  static Uint8List? bytesOf(AppDocument document) {
    if (!document.hasBytes) return null;
    try {
      return base64Decode(document.bytesBase64!);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> save(AppDocument document, {BuildContext? context}) async {
    final bytes = bytesOf(document);
    if (bytes == null) {
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This record has no stored file bytes.')),
        );
      }
      return false;
    }
    return saveBytesToDevice(fileName: document.name, bytes: bytes);
  }

  static Future<void> preview(BuildContext context, AppDocument document) async {
    final bytes = bytesOf(document);
    if (bytes == null) {
      await _showMissing(context, document);
      return;
    }
    if (document.isPdf) {
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000, maxHeight: 760),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.picture_as_pdf, color: AppColors.primaryGold),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          document.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Save a copy',
                        onPressed: () => save(document, context: context),
                        icon: const Icon(Icons.download_rounded),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: PdfPreview(
                    build: (_) async => bytes,
                    pdfFileName: document.name,
                    canChangePageFormat: false,
                    canChangeOrientation: false,
                    canDebug: false,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }
    if (document.isImage) {
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          insetPadding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        document.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: InteractiveViewer(
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Preview unavailable'),
        content: Text(
          '${document.name} is a ${document.type} file. In-app preview supports '
          'PDF and image files. You can save it to this device and open it with '
          'an application that supports this format.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.of(context).pop();
              await save(document, context: context);
            },
            icon: const Icon(Icons.download_rounded),
            label: const Text('Save file'),
          ),
        ],
      ),
    );
  }

  static Future<void> _showMissing(BuildContext context, AppDocument document) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('File not available'),
        content: Text(
          'The metadata for "${document.name}" exists, but its bytes are missing. '
          'This can happen with records created by an older version. Delete and '
          're-upload the file.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
