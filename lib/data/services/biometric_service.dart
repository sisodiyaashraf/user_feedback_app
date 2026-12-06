import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../../core/utils/app_logger.dart';
import '../models/biometric_auth_result.dart';

class BiometricService {
  BiometricService({LocalAuthentication? localAuth})
    : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  Future<bool> isDeviceSupported() => _localAuth.isDeviceSupported();

  Future<BiometricAuthResult> authenticate({
    String reason = 'Verify it is you to export feedback',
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
        AppLogger.bio('result=authenticated');
        return const BiometricAuthResult.success();
      }
      AppLogger.bio('result=failed');
      return const BiometricAuthResult(
        status: BiometricAuthStatus.failed,
        errorMessage: 'Authentication was not completed.',
      );
    } on LocalAuthException catch (error) {
      final mapped = _mapLocalAuthException(error);
      AppLogger.bio('result=${mapped.status.name} code=${error.code.name}');
      return mapped;
    } on PlatformException catch (error) {
      AppLogger.bio('result=platform_error code=${error.code}');
      return BiometricAuthResult(
        status: BiometricAuthStatus.failed,
        errorMessage: error.message?.isNotEmpty == true
            ? error.message!
            : 'Authentication could not be started on this device.',
      );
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
