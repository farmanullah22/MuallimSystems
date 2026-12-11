import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Minimal session persistence abstraction so tests can use an in-memory store.
abstract class SessionStore {
  Future<Map<String, dynamic>?> read();
  Future<void> write(Map<String, dynamic> value);
  Future<void> clear();
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const _key = 'muallim_session_v1';
  final FlutterSecureStorage _storage;

  @override
  Future<Map<String, dynamic>?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(Map<String, dynamic> value) async {
    try {
      await _storage.write(key: _key, value: jsonEncode(value));
    } catch (_) {
      // The caller still has a valid in-memory session; the next launch will
      // simply require a login if the platform store is unavailable.
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {
      // Nothing else to do: an unreadable/undeletable session is ignored.
    }
  }
}

class MemorySessionStore implements SessionStore {
  Map<String, dynamic>? _value;

  @override
  Future<Map<String, dynamic>?> read() async => _value == null ? null : {..._value!};

  @override
  Future<void> write(Map<String, dynamic> value) async => _value = {...value};

  @override
  Future<void> clear() async => _value = null;
}
