import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:local_auth/local_auth.dart';
import 'package:user_feedback_app/data/models/biometric_auth_result.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/services/auth_error_mapper.dart';
import 'package:user_feedback_app/data/services/biometric_service.dart';
import 'package:user_feedback_app/data/services/form_draft_service.dart';
import 'package:user_feedback_app/data/services/media_store_channel.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_media_helper.dart';

class _FakeLocalAuth implements LocalAuthentication {
  bool supported = true;
  bool? lastBiometricOnly;
  bool nextResult = true;
  Object? nextError;

  @override
  Future<bool> isDeviceSupported() async => supported;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<Object> authMessages = const <Object>[],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    lastBiometricOnly = biometricOnly;
    if (nextError != null) throw nextError!;
    return nextResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Auth error mapping', () {
    test('maps GoogleSignInException codes cleanly', () {
      expect(
        mapGoogleSignInException(
          const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
        ),
        isNull,
      );
      expect(
        mapGoogleSignInException(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.clientConfigurationError,
            description: 'ApiException: 10',
          ),
        )?.message,
        contains('SHA fingerprint'),
      );
      expect(
        mapGoogleSignInException(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.unknownError,
            description: 'network timeout',
          ),
        )?.message,
        contains('No internet connection'),
      );
      expect(
        mapGoogleSignInException(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.unknownError,
            description: 'SERVICE_MISSING play services',
          ),
        )?.message,
        contains('Google Play Services'),
      );
    });

    test('maps FirebaseAuthException and SocketException', () {
      expect(
        mapFirebaseAuthException(
          FirebaseAuthException(code: 'network-request-failed'),
        ).message,
        contains('No internet connection'),
      );
      expect(
        mapFirebaseAuthException(
          FirebaseAuthException(code: 'user-disabled'),
        ).message,
        contains('disabled'),
      );
      expect(
        mapUnexpectedAuthError(const SocketException('offline')).message,
        contains('No internet connection'),
      );
    });
  });

  group('BiometricService result mapping', () {
    test('passes biometricOnly=false and maps error codes', () async {
      final fake = _FakeLocalAuth();
      final service = BiometricService(localAuth: fake);

      final ok = await service.authenticate();
      expect(ok.isAuthenticated, isTrue);
      expect(fake.lastBiometricOnly, isFalse);

      fake.supported = false;
      expect((await service.authenticate()).status, BiometricAuthStatus.notSupported);

      fake.supported = true;
      fake.nextError = const LocalAuthException(
        code: LocalAuthExceptionCode.noBiometricsEnrolled,
      );
      expect((await service.authenticate()).status, BiometricAuthStatus.notEnrolled);

      fake.nextError = const LocalAuthException(
        code: LocalAuthExceptionCode.biometricLockout,
      );
      expect((await service.authenticate()).status, BiometricAuthStatus.lockedOut);

      fake.nextError = const LocalAuthException(
        code: LocalAuthExceptionCode.userCanceled,
      );
      expect((await service.authenticate()).status, BiometricAuthStatus.canceled);
    });
  });

  group('MediaStore, picker errors & FormDraftService', () {
    test('maps MediaStore and picker PlatformException codes', () {
      expect(
        MediaStoreChannel.mapMediaStoreFailure(
          PlatformException(code: 'permission_denied'),
        ).code,
        'permission_denied',
      );
      expect(
        MediaStoreChannel.mapMediaStoreFailure(
          PlatformException(code: 'insufficient_storage'),
        ).message,
        contains('Not enough storage space'),
      );
      expect(
        mapMediaPickError(PlatformException(code: 'camera_access_denied')),
        contains('Camera permission was denied'),
      );
      expect(
        mapMediaPickError(PlatformException(code: 'photo_access_denied')),
        contains('Photo library permission was denied'),
      );
    });

    test('FormDraftService saves, restores, and clears draft state', () async {
      final tempDir = await Directory.systemTemp.createTemp('draft_test_');
      final service = FormDraftService(directoryProvider: () async => tempDir);

      await service.saveDraft(const FormDraftData(
        userName: 'Alex',
        userEmail: 'alex@example.com',
        userContact: '5551234',
        category: 'Crash',
        bugTitle: 'Freeze',
        description: 'On tap',
        mediaItems: [MediaItem(uri: 'content://media/1', type: MediaType.image)],
      ));

      final restored = await service.loadDraft();
      expect(restored?.userName, 'Alex');
      expect(restored?.category, 'Crash');
      expect(restored?.mediaItems, hasLength(1));

      await service.clearDraft();
      expect(await service.loadDraft(), isNull);
      await tempDir.delete(recursive: true);
    });
  });
}
