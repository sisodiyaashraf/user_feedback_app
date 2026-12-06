import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/utils/app_logger.dart';

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

AuthException? mapGoogleSignInException(GoogleSignInException error) {
  if (error.code == GoogleSignInExceptionCode.canceled) {
    AppLogger.auth('signIn canceled by user');
    return null;
  }

  final desc = (error.description ?? '').toLowerCase();
  if (error.code == GoogleSignInExceptionCode.clientConfigurationError ||
      error.code == GoogleSignInExceptionCode.providerConfigurationError ||
      desc.contains('10') ||
      desc.contains('developer_error')) {
    AppLogger.auth(
      'SHA fingerprint not registered in Firebase (ApiException 10 / DEVELOPER_ERROR)',
    );
    return const AuthException(
      'Google Sign-In is not configured for this build. '
      'Please verify the SHA fingerprint in Firebase.',
    );
  }

  if (desc.contains('network') || desc.contains('socket') || desc.contains('timeout')) {
    AppLogger.auth('signIn network error code=${error.code.name}');
    return const AuthException(
      'No internet connection. Connect to Wi-Fi or mobile data and try again.',
    );
  }

  if (desc.contains('play services') || desc.contains('service_invalid') || desc.contains('service_missing')) {
    AppLogger.auth('signIn play services error code=${error.code.name}');
    return const AuthException(
      'Google Play Services is missing or outdated on this device.',
    );
  }

  AppLogger.auth('signIn google error code=${error.code.name}');
  return AuthException(error.description ?? 'Google Sign-In failed.');
}

AuthException mapFirebaseAuthException(FirebaseAuthException error) {
  AppLogger.auth('signIn firebase error code=${error.code}');
  return switch (error.code) {
    'network-request-failed' => const AuthException(
      'No internet connection. Please connect and try again.',
    ),
    'user-disabled' => const AuthException(
      'This Google account has been disabled.',
    ),
    'invalid-credential' => const AuthException(
      'Google authentication expired. Please try again.',
    ),
    'account-exists-with-different-credential' => const AuthException(
      'An account already exists with a different sign-in method.',
    ),
    _ => AuthException(error.message ?? 'Firebase authentication failed.'),
  };
}

AuthException mapUnexpectedAuthError(Object error) {
  if (error is AuthException) return error;
  if (error is SocketException) {
    return const AuthException(
      'No internet connection. Please connect and try again.',
    );
  }
  AppLogger.auth('signIn unexpected error=${error.runtimeType}');
  return const AuthException('Unable to sign in right now. Please try again.');
}
