import 'package:local_auth/local_auth.dart';

import '../models/biometric_auth_result.dart';

class BiometricService {
  BiometricService({LocalAuthentication? localAuth})
    : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  Future<bool> isDeviceSupported() => _localAuth.isDeviceSupported();

  Future<BiometricAuthResult> authenticate({
    String reason = 'Verify your identity to export feedback data',
  }) async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      if (!supported) {
        return const BiometricAuthResult(
          status: BiometricAuthStatus.notSupported,
          errorMessage: 'Biometric or device credential unlock is unavailable.',
        );
      }

      final authenticated = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
      );

      if (authenticated) {
        return const BiometricAuthResult.success();
      }
      return const BiometricAuthResult(
        status: BiometricAuthStatus.failed,
        errorMessage: 'Authentication was not completed.',
      );
    } on LocalAuthException catch (error) {
      return _mapLocalAuthException(error);
    }
  }

  BiometricAuthResult _mapLocalAuthException(LocalAuthException error) {
    return switch (error.code) {
      LocalAuthExceptionCode.noBiometricsEnrolled ||
      LocalAuthExceptionCode.noCredentialsSet => const BiometricAuthResult(
        status: BiometricAuthStatus.notEnrolled,
        errorMessage:
            'No biometrics or screen lock PIN/password enrolled on this device.',
      ),
      LocalAuthExceptionCode.noBiometricHardware ||
      LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable ||
      LocalAuthExceptionCode.uiUnavailable => const BiometricAuthResult(
        status: BiometricAuthStatus.notSupported,
        errorMessage: 'Authentication hardware is unavailable on this device.',
      ),
      LocalAuthExceptionCode.userCanceled ||
      LocalAuthExceptionCode.systemCanceled ||
      LocalAuthExceptionCode.timeout => const BiometricAuthResult(
        status: BiometricAuthStatus.canceled,
        errorMessage: 'Authentication was canceled.',
      ),
      LocalAuthExceptionCode.temporaryLockout ||
      LocalAuthExceptionCode.biometricLockout => const BiometricAuthResult(
        status: BiometricAuthStatus.lockedOut,
        errorMessage: 'Too many failed attempts. Try again later.',
      ),
      _ => BiometricAuthResult(
        status: BiometricAuthStatus.failed,
        errorMessage: error.description ?? 'Authentication failed.',
      ),
    };
  }
}
