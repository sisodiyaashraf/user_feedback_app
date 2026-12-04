import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/data/models/biometric_auth_result.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/services/biometric_service.dart';
import 'package:user_feedback_app/data/services/database_service.dart';
import 'package:user_feedback_app/data/services/export_service.dart';
import 'package:user_feedback_app/data/services/media_store_channel.dart';
import 'package:user_feedback_app/features/export/bloc/export_bloc.dart';
import 'package:user_feedback_app/features/export/bloc/export_event.dart';
import 'package:user_feedback_app/features/export/bloc/export_state.dart';

class _FakeBiometricService extends BiometricService {
  BiometricAuthResult nextResult = const BiometricAuthResult.success();

  @override
  Future<BiometricAuthResult> authenticate({
    String reason = 'Verify your identity to export feedback data',
  }) async {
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
  }) async {
    saveCalls += 1;
    return SavedMediaStoreFile(
      uri: 'content://media/external/downloads/99',
      displayPath: 'Download/$fileName',
    );
  }
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('ExportBloc', () {
    late DatabaseService dbService;
    late _FakeBiometricService biometricService;
    late _FakeMediaStoreChannel mediaStoreChannel;
    late ExportBloc bloc;

    setUp(() {
      dbService = DatabaseService.forTesting(dbPath: inMemoryDatabasePath);
      biometricService = _FakeBiometricService();
      mediaStoreChannel = _FakeMediaStoreChannel();
      bloc = ExportBloc(
        biometricService: biometricService,
        databaseService: dbService,
        exportService: ExportService(mediaStoreChannel: mediaStoreChannel),
      );
    });

    tearDown(() async {
      await bloc.close();
      await dbService.close();
    });

    test('aborts export when biometric authentication fails', () async {
      biometricService.nextResult = const BiometricAuthResult(
        status: BiometricAuthStatus.notEnrolled,
        errorMessage: 'No biometrics enrolled.',
      );

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          const ExportAuthenticating(),
          const ExportFailure('No biometrics enrolled.'),
        ]),
      );

      bloc.add(const ExportRequested());
      await expectation;
      expect(mediaStoreChannel.saveCalls, 0);
    });

    test('emits ExportEmpty when authenticated and database has no entries', () async {
      final expectation = expectLater(
        bloc.stream,
        emitsInOrder([
          const ExportAuthenticating(),
          const ExportInProgress(),
          const ExportEmpty(),
        ]),
      );

      bloc.add(const ExportRequested());
      await expectation;
      expect(mediaStoreChannel.saveCalls, 0);
    });

    test('exports CSV and emits ExportSuccess when authenticated with data', () async {
      await dbService.insertFeedback(
        FeedbackEntry(
          ownerEmail: 'owner@example.com',
          userName: 'Alex',
          userEmail: 'alex@example.com',
          userContact: '5550101',
          bugTitle: 'Audio issue',
          description: 'No sound on playback',
          deviceModel: 'Pixel 8 (Android 14)',
          createdAt: DateTime(2026, 12, 4, 20, 10),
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
            startsWith('Download/feedback_export_'),
          ),
        ]),
      );

      bloc.add(const ExportRequested());
      await expectation;
      expect(mediaStoreChannel.saveCalls, 1);
    });
  });
}
