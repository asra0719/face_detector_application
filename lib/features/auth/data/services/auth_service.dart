// lib/features/auth/data/services/auth_service.dart
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import '../../../../core/security/secure_storage_service.dart';
import '../../../../core/error/failures.dart';

class AuthService {
  final SecureStorageService _storage;
  final LocalAuthentication _localAuth = LocalAuthentication();

  AuthService({required SecureStorageService storage}) : _storage = storage;

  Future<bool> validatePin(String pin) async {
    return await _storage.validatePin(pin);
  }

  Future<void> changePin(String oldPin, String newPin) async {
    if (!await validatePin(oldPin)) {
      throw const AuthFailure('Current PIN is incorrect.');
    }
    if (newPin.length < 4) {
      throw const AuthFailure('New PIN must be at least 4 digits.');
    }
    await _storage.setAdminPin(newPin);
  }

  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      return canCheck && isDeviceSupported;
    } catch (e) {
      debugPrint('Biometric check error: $e');
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Authenticate to access admin features',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } catch (e) {
      debugPrint('Biometric auth error: $e');
      return false;
    }
  }
}
