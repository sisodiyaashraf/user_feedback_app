import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/data/models/biometric_auth_result.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/repositories/sqlite_feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/biometric_service.dart';
import 'package:user_feedback_app/data/services/database_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/export_service.dart';
import 'package:user_feedback_app/data/services/media_service.dart';
import 'package:user_feedback_app/data/services/media_store_channel.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_bloc.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_event.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_state.dart';
import 'package:user_feedback_app/features/export/bloc/export_bloc.dart';
import 'package:user_feedback_app/features/export/bloc/export_event.dart';
import 'package:user_feedback_app/features/export/bloc/export_state.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_bloc.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_event.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_state.dart';
import 'package:user_feedback_app/features/thank_you/bloc/thank_you_bloc.dart';
import 'package:user_feedback_app/features/thank_you/bloc/thank_you_event.dart';

class _FakeUser extends Fake implements User {
  _FakeUser(this.uid, this.email);
  @override
  final String uid;
  @override
  final String? email;
}

class _FakeAuthService extends AuthService {
  final _ctrl = StreamController<User?>.broadcast();
  User? _user;
  @override
  User? get currentUser => _user;
  @override
  String? get currentUserEmail => _user?.email;
  @override
  Stream<User?> get authStateChanges => _ctrl.stream;
  @override
  Future<User?> signInWithGoogle() async {
    _user = _FakeUser('u1', 'owner@example.com');
    _ctrl.add(_user);
    return _user;
  }

  Future<void> dispose() => _ctrl.close();
}

class _FakeMediaStoreChannel extends MediaStoreChannel {
  Uint8List? csvBytes;
  @override
  Future<SavedMediaStoreFile> saveToDownloads({
    required String fileName,
    required String mimeType,
    String? sourcePath,
    Uint8List? bytes,
    String subFolder = '',
    void Function(double progress)? onProgress,
  }) async {
    if (bytes != null) csvBytes = bytes;
    return SavedMediaStoreFile(
      uri: 'content://media/external/downloads/$fileName',
      displayPath: 'Download/$subFolder/$fileName',
    );
  }
}

class _FakeDeviceService extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'Realme RMX5110 (Android 16)';
}

class _FakeBiometricService extends BiometricService {
  @override
  Future<BiometricAuthResult> authenticate({String reason = ''}) async =>
      const BiometricAuthResult.success();
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test(
    'end-to-end BLoC flow: sign in, two submissions, thank you reset, DB, and CSV export',
    () async {
      final navSteps = <String>[];
      final authService = _FakeAuthService();
      final channel = _FakeMediaStoreChannel();
      final db = DatabaseService.forTesting(dbPath: inMemoryDatabasePath);
      final repo = SqliteFeedbackRepository(databaseService: db);
      final authBloc = AuthBloc(authService: authService);
      final formBloc = FeedbackFormBloc(
        deviceService: _FakeDeviceService(),
        feedbackRepository: repo,
        authService: authService,
        mediaService: MediaService(mediaStoreChannel: channel),
      );
      final exportBloc = ExportBloc(
        biometricService: _FakeBiometricService(),
        feedbackRepository: repo,
        exportService: ExportService(mediaStoreChannel: channel),
        authService: authService,
      );

      authBloc.add(const GoogleSignInRequested());
      await expectLater(authBloc.stream, emitsThrough(isA<Authenticated>()));
      navSteps.add('/user-details');

      for (var i = 1; i <= 2; i++) {
        formBloc
          ..add(UserNameChanged('Reporter $i'))
          ..add(UserEmailChanged('r$i@test.com'))
          ..add(const UserContactChanged('5551234567'))
          ..add(const UserDetailsSubmitted());
        await expectLater(
          formBloc.stream,
          emitsThrough(
            isA<FeedbackFormState>().having(
              (s) => s.userDetailsValidTick,
              'tick',
              i,
            ),
          ),
        );
        navSteps.add('/bug-description');

        formBloc
          ..add(const CategorySelected('Crash'))
          ..add(BugTitleChanged('Title $i'))
          ..add(const BugDescriptionChanged('Steps to reproduce clearly.'))
          ..add(const BugDescriptionSubmitted());
        await expectLater(
          formBloc.stream,
          emitsThrough(
            isA<FeedbackFormState>().having(
              (s) => s.bugDescriptionValidTick,
              'tick',
              i,
            ),
          ),
        );
        navSteps.add('/media');

        formBloc
          ..add(
            MediaAdded(
              MediaItem(uri: '/tmp/shot_$i.jpg', type: MediaType.image),
            ),
          )
          ..add(const FeedbackSubmitted());
        await expectLater(
          formBloc.stream,
          emitsThrough(
            isA<FeedbackFormState>().having(
              (s) => s.submissionStatus,
              'status',
              isA<SubmissionSuccess>(),
            ),
          ),
        );
        navSteps.add('/thank-you');

        final tyBloc = ThankYouBloc(
          initialSeconds: 1,
          tickDuration: const Duration(milliseconds: 10),
        );
        tyBloc.add(const ThankYouStarted());
        await expectLater(
          tyBloc.stream,
          emitsThrough(
            isA<dynamic>().having((s) => s.shouldRedirect, 'redirect', true),
          ),
        );
        await tyBloc.close();
        formBloc.add(const FeedbackFormReset());
        await Future<void>.delayed(Duration.zero);
        navSteps.add('/user-details');
      }

      expect(await repo.countAll('owner@example.com'), 2);
      expect(navSteps, [
        '/user-details',
        '/bug-description',
        '/media',
        '/thank-you',
        '/user-details',
        '/bug-description',
        '/media',
        '/thank-you',
        '/user-details',
      ]);

      exportBloc.add(const ExportRequested());
      await expectLater(exportBloc.stream, emitsThrough(isA<ExportSuccess>()));

      final parsed = csv.decode(utf8.decode(channel.csvBytes!.sublist(3)));
      expect(parsed, hasLength(3));
      expect(parsed[0], ExportService.csvHeaders);
      expect(
        parsed.skip(1).map((r) => r[2]),
        containsAll(['[Crash] Title 1', '[Crash] Title 2']),
      );

      await authBloc.close();
      await formBloc.close();
      await exportBloc.close();
      await db.close();
      await authService.dispose();
    },
  );
}
