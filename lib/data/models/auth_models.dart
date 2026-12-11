class OwnerAccount {
  OwnerAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.passwordHash,
    required this.passwordSalt,
    required this.iterations,
    required this.recoveryHash,
    required this.recoverySalt,
    this.biometricEnabled = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  final String id;
  final String name;
  final String email;
  final String passwordHash;
  final String passwordSalt;
  final int iterations;
  final String recoveryHash;
  final String recoverySalt;
  final bool biometricEnabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  OwnerAccount copyWith({
    String? name,
    String? email,
    String? passwordHash,
    String? passwordSalt,
    int? iterations,
    String? recoveryHash,
    String? recoverySalt,
    bool? biometricEnabled,
    DateTime? updatedAt,
  }) =>
      OwnerAccount(
        id: id,
        name: name ?? this.name,
        email: email ?? this.email,
        passwordHash: passwordHash ?? this.passwordHash,
        passwordSalt: passwordSalt ?? this.passwordSalt,
        iterations: iterations ?? this.iterations,
        recoveryHash: recoveryHash ?? this.recoveryHash,
        recoverySalt: recoverySalt ?? this.recoverySalt,
        biometricEnabled: biometricEnabled ?? this.biometricEnabled,
        createdAt: createdAt,
        updatedAt: updatedAt ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'passwordHash': passwordHash,
        'passwordSalt': passwordSalt,
        'iterations': iterations,
        'recoveryHash': recoveryHash,
        'recoverySalt': recoverySalt,
        'biometricEnabled': biometricEnabled,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory OwnerAccount.fromJson(Map<String, dynamic> json) => OwnerAccount(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        passwordHash: json['passwordHash'] as String? ?? '',
        passwordSalt: json['passwordSalt'] as String? ?? '',
        iterations: (json['iterations'] as num?)?.toInt() ?? 120000,
        recoveryHash: json['recoveryHash'] as String? ?? '',
        recoverySalt: json['recoverySalt'] as String? ?? '',
        biometricEnabled: json['biometricEnabled'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
      );
}

class AuthState {
  const AuthState({
    this.needsSetup = true,
    this.isAuthenticated = false,
    this.ownerName,
    this.ownerEmail,
    this.expiresAt,
    this.busy = false,
    this.error,
    this.recoveryCode,
  });

  final bool needsSetup;
  final bool isAuthenticated;
  final String? ownerName;
  final String? ownerEmail;
  final DateTime? expiresAt;
  final bool busy;
  final String? error;

  /// Only populated immediately after setup / recovery-code regeneration so the
  /// UI can show it once. It is never persisted or displayed again automatically.
  final String? recoveryCode;

  bool get sessionExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);

  AuthState copyWith({
    bool? needsSetup,
    bool? isAuthenticated,
    String? ownerName,
    String? ownerEmail,
    DateTime? expiresAt,
    bool? busy,
    String? error,
    String? recoveryCode,
    bool clearError = false,
    bool clearRecoveryCode = false,
    bool clearExpiry = false,
  }) =>
      AuthState(
        needsSetup: needsSetup ?? this.needsSetup,
        isAuthenticated: isAuthenticated ?? this.isAuthenticated,
        ownerName: ownerName ?? this.ownerName,
        ownerEmail: ownerEmail ?? this.ownerEmail,
        expiresAt: clearExpiry ? null : expiresAt ?? this.expiresAt,
        busy: busy ?? this.busy,
        error: clearError ? null : error ?? this.error,
        recoveryCode: clearRecoveryCode ? null : recoveryCode ?? this.recoveryCode,
      );
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}
