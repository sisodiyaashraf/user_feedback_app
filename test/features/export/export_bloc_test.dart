import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/data/models/biometric_auth_result.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/repositories/sqlite_feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/biometric_service.dart';
import 'package:user_feedback_app/data/services/database_service.dart';
import 'package:user_feedback_app/data/services/export_service.dart';
import 'package:user_feedback_app/data/services/media_store_channel.dart';
import 'package:user_feedback_app/features/export/bloc/export_bloc.dart';
import 'package:user_feedback_app/features/export/bloc/export_event.dart';
import 'package:user_feedback_app/features/export/bloc/export_state.dart';

class _FakeAuthService extends AuthService {
  _FakeAuthService(this.email);
  String? email;

  @override
  String? get currentUserEmail => email;
}

class _FakeBiometricService extends BiometricService {
  BiometricAuthResult nextResult = const BiometricAuthResult.success();
  int authCalls = 0;

  @override
  Future<BiometricAuthResult> authenticate({
    String reason = 'Verify it is you to export feedback',
  }) async {
    authCalls += 1;
    return nextResult;
  }
}

class _FakeMediaStoreChannel extends MediaStoreChannel {
  int saveCalls = 0;

  @override
  Future<SavedMediaStoreFile> saveToDownloads({
    required String fileName,
    required String mimeType,
    String? sourcePath,
    Uint8List? bytes,
    String subFolder = '',
    void Function(double progress)? onProgress,
  }) async {
    saveCalls += 1;
    return SavedMediaStoreFile(
      uri: 'content://media/external/downloads/99',
      displayPath: 'Download/$subFolder/$fileName',
    );
  }
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('ExportBloc', () {
    late DatabaseService dbService;
    late SqliteFeedbackRepository repository;
    late _FakeAuthService authService;
    late _FakeBiometricService biometricService;
    late _FakeMediaStoreChannel mediaStoreChannel;
    late ExportBloc bloc;

    setUp(() {
      dbService = DatabaseService.forTesting(dbPath: inMemoryDatabasePath);
      repository = SqliteFeedbackRepository(databaseService: dbService);
      authService = _FakeAuthService('owner@example.com');
      biometricService = _FakeBiometricService();
      mediaStoreChannel = _FakeMediaStoreChannel();
      bloc = ExportBloc(
        biometricService: biometricService,
        feedbackRepository: repository,
        exportService: ExportService(mediaStoreChannel: mediaStoreChannel),
        authService: authService,
      );
    });

    tearDown(() async {
      await bloc.close();
      await dbService.close();
    });

    test(
      'emits ExportEmpty without calling biometrics when no data exists',
      () async {
        final expectation = expectLater(
          bloc.stream,
          emitsInOrder([const ExportEmpty()]),
        );

        bloc.add(const ExportRequested());
        await expectation;
        expect(biometricService.authCalls, 0);
        expect(mediaStoreChannel.saveCalls, 0);
      },
    );

    test(
      'calls biometric before export and aborts with no file when cancelled',
      () async {
        await repository.insertFeedback(
          FeedbackEntry(
            ownerEmail: 'owner@example.com',
            userName: 'Alex',
            userEmail: 'alex@example.com',
            userContact: '5550101',
            bugTitle: 'Audio issue',
            description: 'No sound on playback',
            deviceModel: 'Pixel 8 (Android 14)',
            createdAt: DateTime(2026, 12, 5, 10, 0),
          ),
        );
        biometricService.nextResult = const BiometricAuthResult(
          status: BiometricAuthStatus.canceled,
          errorMessage: 'Authentication was canceled.',
        );

        final expectation = expectLater(
          bloc.stream,
          emitsInOrder([
            const ExportAuthenticating(),
            const ExportFailure('Authentication was canceled.'),
          ]),
        );

        bloc.add(const ExportRequested());
        await expectation;
        expect(biometricService.authCalls, 1);
        expect(mediaStoreChannel.saveCalls, 0);
      },
    );

    test('isolates export by signed-in owner email', () async {
      await repository.insertFeedback(
        FeedbackEntry(
          ownerEmail: 'ownerA@example.com',
          userName: 'Alex',
          userEmail: 'alex@example.com',
          userContact: '5550101',
          bugTitle: 'Private bug',
          description: 'Owner A only',
          deviceModel: 'Pixel 8 (Android 14)',
          createdAt: DateTime(2026, 12, 5, 10, 0),
        ),
      );
      authService.email = 'ownerB@example.com';

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([const ExportEmpty()]),
      );

      bloc.add(const ExportRequested());
      await expectation;
      expect(biometricService.authCalls, 0);
      expect(mediaStoreChannel.saveCalls, 0);
    });

    test('authenticates first then exports CSV for current owner', () async {
      await repository.insertFeedback(
        FeedbackEntry(
          ownerEmail: 'owner@example.com',
          userName: 'Alex',
          userEmail: 'alex@example.com',
          userContact: '5550101',
          bugTitle: 'Audio issue',
          description: 'No sound on playback',
          deviceModel: 'Pixel 8 (Android 14)',
          createdAt: DateTime(2026, 12, 5, 10, 0),
        ),
      );

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          const ExportAuthenticating(),
          const ExportInProgress(),
          isA<ExportSuccess>().having(
            (s) => s.path,
            'path',
            startsWith('Download/UserFeedback/feedback_export_'),
          ),
        ]),
      );

      bloc.add(const ExportRequested());
      await expectation;
      expect(biometricService.authCalls, 1);
      expect(mediaStoreChannel.saveCalls, 1);
    });

    test(
      'emits ExportFailure when biometrics are not supported on device',
      () async {
        await repository.insertFeedback(
          FeedbackEntry(
            ownerEmail: 'owner@example.com',
            userName: 'Alex',
            userEmail: 'alex@example.com',
            userContact: '5550101',
            bugTitle: 'Audio issue',
            description: 'No sound on playback',
            deviceModel: 'Pixel 8 (Android 14)',
            createdAt: DateTime(2026, 12, 5, 10, 0),
          ),
        );
        biometricService.nextResult = const BiometricAuthResult(
          status: BiometricAuthStatus.notSupported,
          errorMessage: 'Biometric or device credential unlock is unavailable.',
        );

        final expectation = expectLater(
          bloc.stream,
          emitsInOrder([
            const ExportAuthenticating(),
            const ExportFailure(
              'Biometric or device credential unlock is unavailable.',
            ),
          ]),
        );

        bloc.add(const ExportRequested());
        await expectation;
        expect(mediaStoreChannel.saveCalls, 0);
      },
    );
  });
}
