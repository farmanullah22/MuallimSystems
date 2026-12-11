import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Saves bytes through the native save dialog. On desktop the dialog returns a
/// path, so the bytes are written explicitly; on mobile the plugin writes them.
Future<bool> saveBytesToDevice({
  required String fileName,
  required Uint8List bytes,
}) async {
  final path = await FilePicker.platform.saveFile(
    dialogTitle: 'Save $fileName',
    fileName: fileName,
  );
  if (path == null) return false;
  await File(path).writeAsBytes(bytes, flush: true);
  return true;
}
