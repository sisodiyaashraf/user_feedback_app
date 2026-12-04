import 'package:equatable/equatable.dart';

enum BiometricAuthStatus {
  authenticated,
  canceled,
  notEnrolled,
  notSupported,
  lockedOut,
  failed,
}

class BiometricAuthResult extends Equatable {
  const BiometricAuthResult({
    required this.status,
    this.errorMessage,
  });

  const BiometricAuthResult.success()
    : status = BiometricAuthStatus.authenticated,
      errorMessage = null;

  final BiometricAuthStatus status;
  final String? errorMessage;

  bool get isAuthenticated => status == BiometricAuthStatus.authenticated;

  @override
  List<Object?> get props => [status, errorMessage];
}
