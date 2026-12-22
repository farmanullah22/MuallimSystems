import 'package:uuid/uuid.dart';

import '../local/local_database.dart';
import '../models/auth_models.dart';
import '../services/password_hasher.dart';
import '../services/session_store.dart';

class AuthSetupResult {
  const AuthSetupResult({required this.state, required this.recoveryCode});
  final AuthState state;
  final String recoveryCode;
}

class PasswordChangeResult {
  const PasswordChangeResult({required this.state, required this.recoveryCode});
  final AuthState state;
  final String recoveryCode;
}

/// Local authentication. Passwords are stored only as PBKDF2 hashes.
class AuthRepository {
  AuthRepository({
    required LocalDatabase database,
    SessionStore? sessionStore,
  })  : _database = database,
        _sessionStore = sessionStore ?? SecureSessionStore();

  static const Duration sessionDuration = Duration(days: 30);
  static const int _maxAttempts = 5;
  static const Duration _lockoutDuration = Duration(seconds: 45);

  final LocalDatabase _database;
  final SessionStore _sessionStore;

  int _failedAttempts = 0;
  DateTime? _lockedUntil;

  String _normalizeEmail(String value) => value.trim().toLowerCase();

  bool _isValidEmail(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);

  Future<OwnerAccount?> loadOwner() async {
    final json = await _database.loadOwnerJson();
    if (json == null) return null;
    return OwnerAccount.fromJson(json);
  }

  Future<AuthState> restore() async {
    final owner = await loadOwner();
    if (owner == null) {
      await _sessionStore.clear();
      return const AuthState(needsSetup: true);
    }
    final session = await _sessionStore.read();
    if (session == null) {
      return AuthState(
        needsSetup: false,
        ownerName: owner.name,
        ownerEmail: owner.email,
        isAuthenticated: false,
      );
    }
    final email = _normalizeEmail(session['email'] as String? ?? '');
    final expiresAt = DateTime.tryParse(session['expiresAt'] as String? ?? '');
    final tokenOk = (session['token'] as String? ?? '').isNotEmpty;
    if (!tokenOk ||
        expiresAt == null ||
        DateTime.now().isAfter(expiresAt) ||
        email != _normalizeEmail(owner.email)) {
      await _sessionStore.clear();
      return AuthState(
        needsSetup: false,
        ownerName: owner.name,
        ownerEmail: owner.email,
        isAuthenticated: false,
      );
    }
    return AuthState(
      needsSetup: false,
      isAuthenticated: true,
      ownerName: owner.name,
      ownerEmail: owner.email,
      expiresAt: expiresAt,
      activePortal: WorkspacePortal.fromName(session['portal'] as String?),
    );
  }

  Future<AuthSetupResult> completeSetup({
    required String name,
    required String email,
    required String password,
  }) async {
    if (await loadOwner() != null) {
      throw const AuthException('This device already has an owner account.');
    }
    final cleanName = name.trim();
    final cleanEmail = _normalizeEmail(email);
    if (cleanName.isEmpty) throw const AuthException('Please enter your full name.');
    if (!_isValidEmail(cleanEmail)) {
      throw const AuthException('Please enter a valid email address.');
    }
    final passwordError = PasswordHasher.validatePassword(password);
    if (passwordError != null) throw AuthException(passwordError);

    final salt = PasswordHasher.generateSalt();
    final recoveryCode = PasswordHasher.generateRecoveryCode();
    final recoverySalt = PasswordHasher.generateSalt();
    final now = DateTime.now();
    final owner = OwnerAccount(
      id: const Uuid().v4(),
      name: cleanName,
      email: cleanEmail,
      passwordHash: PasswordHasher.hash(password, salt),
      passwordSalt: salt,
      iterations: PasswordHasher.defaultIterations,
      recoveryHash: PasswordHasher.hash(
        PasswordHasher.normalizeRecoveryCode(recoveryCode),
        recoverySalt,
      ),
      recoverySalt: recoverySalt,
      createdAt: now,
      updatedAt: now,
    );
    await _database.saveOwnerJson(owner.toJson());
    final state = await _startSession(owner);
    return AuthSetupResult(state: state, recoveryCode: recoveryCode);
  }

  Future<AuthState> signIn({
    String? email,
    required String password,
    WorkspacePortal portal = WorkspacePortal.personal,
  }) async {
    final locked = _lockedUntil;
    if (locked != null && DateTime.now().isBefore(locked)) {
      final seconds = locked.difference(DateTime.now()).inSeconds + 1;
      throw AuthException('Too many failed attempts. Try again in $seconds seconds.');
    }
    final owner = await loadOwner();
    if (owner == null) {
      throw const AuthException('No owner account exists. Complete setup first.');
    }
    final effectiveEmail =
        (email == null || email.trim().isEmpty) ? owner.email : email;
    final matches = _normalizeEmail(effectiveEmail) == _normalizeEmail(owner.email) &&
        PasswordHasher.verify(
          password,
          owner.passwordSalt,
          owner.passwordHash,
          iterations: owner.iterations,
        );
    if (!matches) {
      _failedAttempts++;
      if (_failedAttempts >= _maxAttempts) {
        _failedAttempts = 0;
        _lockedUntil = DateTime.now().add(_lockoutDuration);
        throw const AuthException(
          'Too many failed attempts. Account locked for 45 seconds.',
        );
      }
      final remaining = _maxAttempts - _failedAttempts;
      throw AuthException('Invalid password or credentials. $remaining attempt(s) remaining.');
    }
    _failedAttempts = 0;
    _lockedUntil = null;
    return _startSession(owner, portal: portal);
  }

  /// Creates a session after the operating system has successfully verified a
  /// biometric prompt. This is never called from normal password flows.
  Future<AuthState> signInAfterBiometric({
    WorkspacePortal portal = WorkspacePortal.personal,
  }) async {
    final owner = await loadOwner();
    if (owner == null) throw const AuthException('No owner account exists.');
    if (!owner.biometricEnabled) {
      throw const AuthException('Biometric login is disabled for this account.');
    }
    return _startSession(owner, portal: portal);
  }

  Future<void> savePortal(WorkspacePortal portal) async {
    final session = await _sessionStore.read();
    if (session == null) return;
    await _sessionStore.write({
      ...session,
      'portal': portal.name,
    });
  }

  Future<AuthState> _startSession(
    OwnerAccount owner, {
    WorkspacePortal portal = WorkspacePortal.personal,
  }) async {
    final expiresAt = DateTime.now().add(sessionDuration);
    final token = PasswordHasher.randomToken();
    await _sessionStore.write({
      'token': token,
      'email': owner.email,
      'portal': portal.name,
      'expiresAt': expiresAt.toIso8601String(),
    });
    return AuthState(
      needsSetup: false,
      isAuthenticated: true,
      ownerName: owner.name,
      ownerEmail: owner.email,
      expiresAt: expiresAt,
      activePortal: portal,
    );
  }

  Future<void> signOut() => _sessionStore.clear();

  Future<bool> verifyPassword(String password) async {
    final owner = await loadOwner();
    if (owner == null) return false;
    return PasswordHasher.verify(
      password,
      owner.passwordSalt,
      owner.passwordHash,
      iterations: owner.iterations,
    );
  }

  Future<PasswordChangeResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final owner = await loadOwner();
    if (owner == null) throw const AuthException('No owner account exists.');
    if (!await verifyPassword(currentPassword)) {
      throw const AuthException('Current password is incorrect.');
    }
    final error = PasswordHasher.validatePassword(newPassword);
    if (error != null) throw AuthException(error);
    if (currentPassword == newPassword) {
      throw const AuthException('The new password must be different.');
    }
    final salt = PasswordHasher.generateSalt();
    final updated = owner.copyWith(
      passwordHash: PasswordHasher.hash(newPassword, salt),
      passwordSalt: salt,
    );
    await _database.saveOwnerJson(updated.toJson());
    return PasswordChangeResult(
      state: await _startSession(updated),
      recoveryCode: '',
    );
  }

  Future<PasswordChangeResult> resetPasswordWithRecovery({
    required String email,
    required String recoveryCode,
    required String newPassword,
  }) async {
    final owner = await loadOwner();
    if (owner == null) throw const AuthException('No owner account exists.');
    if (_normalizeEmail(email) != _normalizeEmail(owner.email)) {
      throw const AuthException('Email or recovery code is incorrect.');
    }
    final normalized = PasswordHasher.normalizeRecoveryCode(recoveryCode);
    if (normalized.isEmpty ||
        !PasswordHasher.verify(
          normalized,
          owner.recoverySalt,
          owner.recoveryHash,
          iterations: owner.iterations,
        )) {
      throw const AuthException('Email or recovery code is incorrect.');
    }
    final error = PasswordHasher.validatePassword(newPassword);
    if (error != null) throw AuthException(error);
    final passwordSalt = PasswordHasher.generateSalt();
    final recovery = PasswordHasher.generateRecoveryCode();
    final recoverySalt = PasswordHasher.generateSalt();
    final updated = owner.copyWith(
      passwordHash: PasswordHasher.hash(newPassword, passwordSalt),
      passwordSalt: passwordSalt,
      recoveryHash: PasswordHasher.hash(
        PasswordHasher.normalizeRecoveryCode(recovery),
        recoverySalt,
      ),
      recoverySalt: recoverySalt,
    );
    await _database.saveOwnerJson(updated.toJson());
    await _sessionStore.clear();
    _failedAttempts = 0;
    _lockedUntil = null;
    return PasswordChangeResult(
      state: AuthState(
        needsSetup: false,
        ownerName: updated.name,
        ownerEmail: updated.email,
        isAuthenticated: false,
      ),
      recoveryCode: recovery,
    );
  }

  Future<String> regenerateRecoveryCode({required String password}) async {
    final owner = await loadOwner();
    if (owner == null) throw const AuthException('No owner account exists.');
    if (!await verifyPassword(password)) {
      throw const AuthException('Password is incorrect.');
    }
    final recovery = PasswordHasher.generateRecoveryCode();
    final salt = PasswordHasher.generateSalt();
    final updated = owner.copyWith(
      recoveryHash: PasswordHasher.hash(
        PasswordHasher.normalizeRecoveryCode(recovery),
        salt,
      ),
      recoverySalt: salt,
    );
    await _database.saveOwnerJson(updated.toJson());
    return recovery;
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final owner = await loadOwner();
    if (owner == null) throw const AuthException('No owner account exists.');
    await _database.saveOwnerJson(owner.copyWith(biometricEnabled: enabled).toJson());
  }

  Future<void> updateProfile({required String name, required String email}) async {
    final owner = await loadOwner();
    if (owner == null) throw const AuthException('No owner account exists.');
    final cleanName = name.trim();
    final cleanEmail = _normalizeEmail(email);
    if (cleanName.isEmpty) throw const AuthException('Name cannot be empty.');
    if (!_isValidEmail(cleanEmail)) {
      throw const AuthException('Please enter a valid email address.');
    }
    final updated = owner.copyWith(name: cleanName, email: cleanEmail);
    await _database.saveOwnerJson(updated.toJson());
    // Keep an active session valid after the owner changes their email.
    final session = await _sessionStore.read();
    if (session != null) {
      final expiresAt = DateTime.tryParse(session['expiresAt'] as String? ?? '');
      final token = session['token'] as String? ?? '';
      if (token.isNotEmpty && expiresAt != null && DateTime.now().isBefore(expiresAt)) {
        await _sessionStore.write({
          'token': token,
          'email': cleanEmail,
          'expiresAt': expiresAt.toIso8601String(),
        });
      }
    }
  }
}
