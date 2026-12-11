import '../local/local_database.dart';
import '../models/models.dart';

/// Persistence boundary for the application state. UI and business logic never
/// talk to Sembast directly.
class AppRepository {
  AppRepository(this._database);

  final LocalDatabase _database;

  Future<AppState> load() async {
    final json = await _database.loadStateJson();
    if (json == null || json.isEmpty) return AppState.empty();
    try {
      return AppState.fromJson(json);
    } catch (_) {
      // A corrupt snapshot must be reported, not silently replaced, so the
      // caller can show recovery options (restore backup / reset).
      rethrow;
    }
  }

  Future<void> save(AppState state) => _database.saveStateJson(state.toJson());

  Future<Map<String, dynamic>> createBackup() => _database.exportBackup();

  Future<AppState> restoreBackup(Map<String, dynamic> backup) async {
    final json = await _database.restoreBackup(backup);
    return AppState.fromJson(json);
  }

  Future<void> clearBusinessData() => _database.clearBusinessData();

  int get schemaVersion => LocalDatabase.currentSchemaVersion;
}
