import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast/sembast_memory.dart';

Future<Database> openAppDatabase(String name) async {
  final support = await getApplicationSupportDirectory();
  final folder = Directory('${support.path}${Platform.pathSeparator}muallim_group');
  if (!await folder.exists()) {
    await folder.create(recursive: true);
  }
  final path = '${folder.path}${Platform.pathSeparator}$name.db';
  return databaseFactoryIo.openDatabase(path);
}

Future<Database> openMemoryDatabase(String name) {
  return databaseFactoryMemory.openDatabase('$name-${DateTime.now().microsecondsSinceEpoch}.db');
}
