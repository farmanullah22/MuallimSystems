import 'package:local_auth/local_auth.dart';

enum BiometricAvailability {
  available,
  noHardware,
  notEnrolled,
  unsupported,
  error,
}

class BiometricService {
  BiometricService({LocalAuthentication? authentication})
      : _authentication = authentication ?? LocalAuthentication();

  final LocalAuthentication _authentication;

  Future<BiometricAvailability> availability() async {
    try {
      final supported = await _authentication.isDeviceSupported();
      if (!supported) return BiometricAvailability.unsupported;
      final canCheck = await _authentication.canCheckBiometrics;
      if (!canCheck) {
        final enrolled = await _authentication.getAvailableBiometrics();
        return enrolled.isEmpty
            ? BiometricAvailability.notEnrolled
            : BiometricAvailability.available;
      }
      return BiometricAvailability.available;
    } catch (_) {
      return BiometricAvailability.error;
    }
  }

  Future<bool> authenticate({required String reason}) async {
    try {
      return await _authentication.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> cancel() async {
    try {
      await _authentication.stopAuthentication();
    } catch (_) {
      // Nothing to cancel on unsupported platforms.
    }
  }
}
