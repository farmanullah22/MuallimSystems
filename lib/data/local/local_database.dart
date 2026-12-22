import 'package:sembast/sembast.dart';

import '../models/models.dart';
import 'database_factory_web.dart' if (dart.library.io) 'database_factory_io.dart';

/// Versioned local database. The business snapshot is stored in a single
/// record so every mutation is committed atomically (all-or-nothing).
class LocalDatabase {
  LocalDatabase._(this._db);

  final Database _db;

  static const int currentSchemaVersion = 1;
  static const String backupFormat = 'muallim-group-backup';

  static final StoreRef<String, Map<String, dynamic>> _meta =
      StoreRef<String, Map<String, dynamic>>('meta');
  static final StoreRef<String, Map<String, dynamic>> _app =
      StoreRef<String, Map<String, dynamic>>('app');
  static final StoreRef<String, Map<String, dynamic>> _auth =
      StoreRef<String, Map<String, dynamic>>('auth');

  static const _stateKey = 'state';
  static const _ownerKey = 'owner';
  static const _versionKey = 'schemaVersion';

  static Future<LocalDatabase> open({String name = 'muallim_group'}) async {
    final db = await openAppDatabase(name);
    final local = LocalDatabase._(db);
    await local._migrate();
    return local;
  }

  /// Used by unit/widget tests so no platform plugin is required.
  static Future<LocalDatabase> openMemory({String name = 'muallim_group_test'}) async {
    final db = await openMemoryDatabase(name);
    final local = LocalDatabase._(db);
    await local._migrate();
    return local;
  }

  Future<int> get schemaVersion async {
    final record = await _meta.record(_versionKey).get(_db);
    return (record?['version'] as num?)?.toInt() ?? 0;
  }

  Future<void> _migrate() async {
    var version = await schemaVersion;
    if (version > currentSchemaVersion) {
      throw StateError(
        'This data was created by a newer app version (schema $version). '
        'Update the application before opening it.',
      );
    }
    if (version < 1) {
      await _migrationV1();
      version = 1;
    }
    // Future migrations are added here, one incremental step per version.
    await _meta.record(_versionKey).put(_db, {'version': version});
  }

  Future<void> _migrationV1() async {
    final exists = await _app.record(_stateKey).get(_db);
    if (exists == null) {
      await _app.record(_stateKey).put(_db, _emptyState());
    }
  }

  Map<String, dynamic> _emptyState() => <String, dynamic>{
        'personalTransactions': <dynamic>[],
        'companyTransactions': <dynamic>[],
        'archivedPersonalTransactions': <dynamic>[],
        'archivedCompanyTransactions': <dynamic>[],
        'archivedVehicleExpenses': <dynamic>[],
        'categories': <dynamic>[],
        'budgets': <dynamic>[],
        'employees': <dynamic>[],
        'attendance': <dynamic>[],
        'leaveRequests': <dynamic>[],
        'payrollRecords': <dynamic>[],
        'vehicles': <dynamic>[],
        'vehicleExpenses': <dynamic>[],
        'containers': <dynamic>[],
        'documents': <dynamic>[],
        'personalStatements': <dynamic>[],
        'notifications': <dynamic>[],
        'exchangeRates': <dynamic>[],
        'auditLogs': <dynamic>[],
        'settings': <String, dynamic>{},
      };

  /// Returns the raw snapshot map (already JSON-safe).
  Future<Map<String, dynamic>?> loadStateJson() async {
    return _app.record(_stateKey).get(_db);
  }

  Future<void> saveStateJson(Map<String, dynamic> state) async {
    await _db.transaction((txn) async {
      await _app.record(_stateKey).put(txn, state);
    });
  }

  Future<Map<String, dynamic>?> loadOwnerJson() async {
    return _auth.record(_ownerKey).get(_db);
  }

  Future<void> saveOwnerJson(Map<String, dynamic> owner) async {
    await _db.transaction((txn) async {
      await _auth.record(_ownerKey).put(txn, owner);
    });
  }

  Future<void> clearOwner() async {
    await _db.transaction((txn) async {
      await _auth.record(_ownerKey).delete(txn);
    });
  }

  /// Clears business data but keeps the owner account (used by "reset data").
  Future<void> clearBusinessData() async {
    await _db.transaction((txn) async {
      await _app.record(_stateKey).put(txn, _emptyState());
    });
  }

  /// Full backup including business data. Credentials are deliberately not
  /// exported so a backup file cannot be used to attack the account.
  Future<Map<String, dynamic>> exportBackup() async {
    final state = await loadStateJson() ?? _emptyState();
    return <String, dynamic>{
      'format': backupFormat,
      'schemaVersion': currentSchemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'state': state,
    };
  }

  /// Validates and restores a backup. Throws [FormatException] on bad data.
  Future<Map<String, dynamic>> restoreBackup(Map<String, dynamic> backup) async {
    if (backup['format'] != backupFormat) {
      throw const FormatException('This is not a Muallim Group backup file.');
    }
    final version = (backup['schemaVersion'] as num?)?.toInt() ?? 0;
    if (version <= 0 || version > currentSchemaVersion) {
      throw FormatException('Unsupported backup schema version: $version.');
    }
    final rawState = backup['state'];
    if (rawState is! Map) {
      throw const FormatException('The backup does not contain application data.');
    }
    final state = Map<String, dynamic>.from(rawState);
    // Ensure the complete snapshot parses before touching existing data. A
    // malformed backup must never replace a healthy local database.
    final parsed = _parseStateForValidation(state);
    try {
      AppState.fromJson(parsed);
    } catch (error) {
      throw FormatException('The backup contains invalid data: $error');
    }
    await saveStateJson(parsed);
    return parsed;
  }

  Map<String, dynamic> _parseStateForValidation(Map<String, dynamic> state) {
    const listKeys = [
      'personalTransactions',
      'companyTransactions',
      'archivedPersonalTransactions',
      'archivedCompanyTransactions',
      'archivedVehicleExpenses',
      'categories',
      'budgets',
      'employees',
      'attendance',
      'leaveRequests',
      'payrollRecords',
      'vehicles',
      'vehicleExpenses',
      'containers',
      'documents',
      'personalStatements',
      'notifications',
      'exchangeRates',
      'auditLogs',
    ];
    final copy = <String, dynamic>{...state};
    for (final key in listKeys) {
      final value = copy[key];
      if (value == null) {
        copy[key] = <dynamic>[];
      } else if (value is! List) {
        throw FormatException('Invalid backup: "$key" must be a list.');
      } else if (value.any((item) => item is! Map)) {
        throw FormatException('Invalid backup: every "$key" entry must be an object.');
      }
    }
    if (copy['settings'] is! Map) copy['settings'] = <String, dynamic>{};
    return copy;
  }

  Future<void> close() => _db.close();
}
