import 'package:sembast/sembast_memory.dart';
import 'package:sembast_web/sembast_web.dart';

Future<Database> openAppDatabase(String name) {
  return databaseFactoryWeb.openDatabase(name);
}

/// The web build cannot use the memory factory at runtime, but tests compiled
/// for the VM use the IO implementation instead of this file.
Future<Database> openMemoryDatabase(String name) {
  return databaseFactoryMemory.openDatabase(name);
}
