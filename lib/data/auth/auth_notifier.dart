import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mock/app_state.dart';
import '../models/auth_models.dart';
import '../repositories/auth_repository.dart';
import '../services/biometric_service.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => throw UnimplementedError('authRepositoryProvider must be overridden in main().'),
);

final biometricServiceProvider = Provider<BiometricService>((ref) => BiometricService());

final initialAuthStateProvider = Provider<AuthState>(
  (ref) => const AuthState(needsSetup: true),
);

final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    repository: ref.read(authRepositoryProvider),
    biometrics: ref.read(biometricServiceProvider),
    initialState: ref.read(initialAuthStateProvider),
    appState: () => ref.read(appStateProvider.notifier),
  );
});

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier({
    required AuthRepository repository,
    required BiometricService biometrics,
    required AuthState initialState,
    required AppStateNotifier Function() appState,
  })  : _repository = repository,
        _biometrics = biometrics,
        _appState = appState,
        super(initialState);

  final AuthRepository _repository;
  final BiometricService _biometrics;
  final AppStateNotifier Function() _appState;

  void clearError() {
    if (state.error != null) state = state.copyWith(clearError: true);
  }

  void clearRecoveryCode() {
    if (state.recoveryCode != null) state = state.copyWith(clearRecoveryCode: true);
  }

  Future<bool> signIn({
    String? email,
    required String password,
    WorkspacePortal portal = WorkspacePortal.personal,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final next = await _repository.signIn(
        email: email,
        password: password,
        portal: portal,
      );
      state = next;
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        busy: false,
        error: 'Sign in failed unexpectedly. Please try again.',
      );
      return false;
    }
  }

  Future<void> switchPortal(WorkspacePortal portal) async {
    await _repository.savePortal(portal);
    state = state.copyWith(activePortal: portal);
  }

  Future<AuthSetupResult?> completeSetup({
    required String businessName,
    required String ownerName,
    required String email,
    required String password,
    required String baseCurrency,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final result = await _repository.completeSetup(
        name: ownerName,
        email: email,
        password: password,
      );
      String? workspaceError;
      try {
        await _appState().initializeWorkspace(
          businessName: businessName,
          ownerName: ownerName,
          ownerEmail: email,
          baseCurrency: baseCurrency,
        );
      } catch (e) {
        workspaceError = e.toString();
      }
      state = result.state.copyWith(
        recoveryCode: result.recoveryCode,
        error: workspaceError,
      );
      return result;
    } on AuthException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
      return null;
    } catch (_) {
      state = state.copyWith(
        busy: false,
        error: 'Setup could not be completed. Please try again.',
      );
      return null;
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
    state = AuthState(
      needsSetup: false,
      ownerName: state.ownerName,
      ownerEmail: state.ownerEmail,
    );
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final result = await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      state = result.state;
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(busy: false, error: 'Password could not be changed.');
      return false;
    }
  }

  Future<String?> resetPassword({
    required String email,
    required String recoveryCode,
    required String newPassword,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final result = await _repository.resetPasswordWithRecovery(
        email: email,
        recoveryCode: recoveryCode,
        newPassword: newPassword,
      );
      state = result.state.copyWith(recoveryCode: result.recoveryCode);
      return result.recoveryCode;
    } on AuthException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
      return null;
    } catch (_) {
      state = state.copyWith(busy: false, error: 'Password could not be reset.');
      return null;
    }
  }

  Future<String?> regenerateRecoveryCode({required String password}) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final code = await _repository.regenerateRecoveryCode(password: password);
      state = state.copyWith(busy: false, recoveryCode: code);
      return code;
    } on AuthException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
      return null;
    } catch (_) {
      state = state.copyWith(busy: false, error: 'Recovery code could not be regenerated.');
      return null;
    }
  }

  Future<bool> updateProfile({required String name, required String email}) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _repository.updateProfile(name: name, email: email);
      await _appState().updateSettings(
        _appState().state.settings.copyWith(ownerName: name.trim(), ownerEmail: email.trim()),
      );
      state = state.copyWith(
        busy: false,
        ownerName: name.trim(),
        ownerEmail: email.trim(),
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(busy: false, error: 'Profile could not be updated.');
      return false;
    }
  }

  Future<bool> setBiometricEnabled(bool enabled) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _repository.setBiometricEnabled(enabled);
      final settings = _appState().state.settings.copyWith(biometricEnabled: enabled);
      await _appState().updateSettings(settings);
      state = state.copyWith(busy: false);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(busy: false, error: 'Biometric setting could not be saved.');
      return false;
    }
  }

  Future<BiometricAvailability> biometricAvailability() => _biometrics.availability();

  Future<bool> signInWithBiometrics({
    WorkspacePortal portal = WorkspacePortal.personal,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    final availability = await _biometrics.availability();
    if (availability != BiometricAvailability.available) {
      final message = switch (availability) {
        BiometricAvailability.noHardware => 'This device has no biometric hardware.',
        BiometricAvailability.notEnrolled =>
          'No fingerprint or face is enrolled on this device.',
        BiometricAvailability.unsupported =>
          'Biometric login is not supported on this device.',
        BiometricAvailability.error => 'Biometrics are unavailable right now.',
        BiometricAvailability.available => '',
      };
      state = state.copyWith(busy: false, error: message);
      return false;
    }
    final verified = await _biometrics.authenticate(
      reason: 'Authenticate to access Muallim Group',
    );
    if (!verified) {
      state = state.copyWith(
        busy: false,
        error: 'Biometric authentication was cancelled or failed.',
      );
      return false;
    }
    try {
      final next = await _repository.signInAfterBiometric(portal: portal);
      state = next;
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(busy: false, error: 'Biometric sign in failed.');
      return false;
    }
  }
}
