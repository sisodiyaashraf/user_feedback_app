import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/database_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/media_service.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_bloc.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_event.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_state.dart';

class _FakeDeviceService extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'Google Pixel 8 (Android 14)';
}

class _FakeAuthService extends AuthService {
  @override
  User? get currentUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();
}

class _FakeMediaService extends MediaService {
  bool shouldFailOnSave = false;

  @override
  Future<MediaItem> saveToPublicDownloads(MediaItem item) async {
    if (shouldFailOnSave) {
      throw Exception('MediaStore write failed');
    }
    return MediaItem(
      uri: 'content://media/external/downloads/${item.type.name}',
      type: item.type,
    );
  }
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('FeedbackFormBloc', () {
    late DatabaseService dbService;
    late _FakeMediaService mediaService;
    late FeedbackFormBloc bloc;

    setUp(() {
      dbService = DatabaseService.forTesting(dbPath: inMemoryDatabasePath);
      mediaService = _FakeMediaService();
      bloc = FeedbackFormBloc(
        deviceService: _FakeDeviceService(),
        databaseService: dbService,
        authService: _FakeAuthService(),
        mediaService: mediaService,
      );
    });

    tearDown(() async {
      await bloc.close();
      await dbService.close();
    });

    test('validates user details and bug description min 10 chars', () async {
      bloc
        ..add(const UserNameChanged('Alex Morgan'))
        ..add(const UserEmailChanged('alex@example.com'))
        ..add(const UserContactChanged('+1 555 234 5678'))
        ..add(const UserDetailsSubmitted())
        ..add(const BugTitleChanged('Crash'))
        ..add(const BugDescriptionChanged('Too short'))
        ..add(const BugDescriptionSubmitted());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.userDetailsValidTick, 1);
      expect(bloc.state.errors.description, isNotNull);
      expect(bloc.state.bugDescriptionValidTick, 0);

      bloc
        ..add(const BugDescriptionChanged('App crashes when tapping Save.'))
        ..add(const BugDescriptionSubmitted());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.errors.description, isNull);
      expect(bloc.state.bugDescriptionValidTick, 1);
    });

    test('enforces max 5 media items and retries failed submit', () async {
      for (var i = 0; i < 6; i++) {
        bloc.add(MediaAdded(MediaItem(uri: '/tmp/$i.jpg', type: MediaType.image)));
      }
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.mediaItems, hasLength(5));

      mediaService.shouldFailOnSave = true;
      bloc
        ..add(const UserNameChanged('Alex Morgan'))
        ..add(const UserEmailChanged('alex@example.com'))
        ..add(const UserContactChanged('5551234567'))
        ..add(const BugTitleChanged('Save crash'))
        ..add(const BugDescriptionChanged('Fails on tap save button'))
        ..add(const FeedbackSubmitted());
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(bloc.state.submissionStatus, FeedbackSubmissionStatus.failure);
      expect(await dbService.getCount(), 0);

      mediaService.shouldFailOnSave = false;
      bloc.add(const FeedbackSubmitted());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.submissionStatus, FeedbackSubmissionStatus.success);
      expect(await dbService.getCount(), 1);
      final saved = await dbService.getAllFeedback();
      expect(saved.first.mediaPaths, hasLength(5));
    });

    test('resets draft cleanly while preserving device model', () async {
      bloc
        ..add(const FeedbackFormStarted())
        ..add(const UserNameChanged('Alex'))
        ..add(const MediaAdded(MediaItem(uri: '/tmp/1.jpg', type: MediaType.image)))
        ..add(const FeedbackFormReset());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state.userName, isEmpty);
      expect(bloc.state.mediaItems, isEmpty);
      expect(bloc.state.deviceModel, 'Google Pixel 8 (Android 14)');
    });
  });
}
