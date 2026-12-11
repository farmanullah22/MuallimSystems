import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// On web the file picker triggers a browser download using the provided bytes.
Future<bool> saveBytesToDevice({
  required String fileName,
  required Uint8List bytes,
}) async {
  final path = await FilePicker.platform.saveFile(
    dialogTitle: 'Save $fileName',
    fileName: fileName,
    bytes: bytes,
  );
  return path != null;
}
