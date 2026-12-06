import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/repositories/sqlite_feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/database_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/export_service.dart';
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
  String? get currentUserEmail => 'owner@example.com';
}

class _FakeMediaService extends MediaService {
  bool shouldFailOnSave = false;

  @override
  Future<MediaItem> saveToPublicDownloads(
    MediaItem item, {
    int index = 0,
    void Function(double progress)? onProgress,
  }) async {
    if (shouldFailOnSave) {
      throw Exception('MediaStore write failed');
    }
    return MediaItem(
      uri: 'content://media/external/downloads/${item.type.name}_$index',
      type: item.type,
    );
  }
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('FeedbackFormBloc', () {
    late DatabaseService dbService;
    late SqliteFeedbackRepository repository;
    late _FakeMediaService mediaService;
    late FeedbackFormBloc bloc;

    setUp(() {
      dbService = DatabaseService.forTesting(dbPath: inMemoryDatabasePath);
      repository = SqliteFeedbackRepository(databaseService: dbService);
      mediaService = _FakeMediaService();
      bloc = FeedbackFormBloc(
        deviceService: _FakeDeviceService(),
        feedbackRepository: repository,
        authService: _FakeAuthService(),
        mediaService: mediaService,
      );
    });

    tearDown(() async {
      await bloc.close();
      await dbService.close();
    });

    test('requires category, title, and min 10 char description', () async {
      bloc
        ..add(const UserNameChanged('Alex Morgan'))
        ..add(const UserEmailChanged('alex@example.com'))
        ..add(const UserContactChanged('+1 555 234 5678'))
        ..add(const UserDetailsSubmitted())
        ..add(const BugTitleChanged('Crash'))
        ..add(const BugDescriptionChanged('App crashes when tapping Save.'))
        ..add(const BugDescriptionSubmitted());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.userDetailsValidTick, 1);
      expect(bloc.state.errors.category, isNotNull);
      expect(bloc.state.bugDescriptionValidTick, 0);

      bloc
        ..add(const CategorySelected('Crash'))
        ..add(const BugDescriptionSubmitted());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.category, 'Crash');
      expect(bloc.state.errors.category, isNull);
      expect(bloc.state.bugDescriptionValidTick, 1);
    });

    test(
      'saves category into FeedbackEntry and formats CSV Bug/Issue',
      () async {
        for (var i = 0; i < 6; i++) {
          bloc.add(
            MediaAdded(MediaItem(uri: '/tmp/$i.jpg', type: MediaType.image)),
          );
        }
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.mediaItems, hasLength(5));

        mediaService.shouldFailOnSave = true;
        final failFuture = expectLater(
          bloc.stream,
          emitsThrough(
            isA<FeedbackFormState>().having(
              (s) => s.submissionStatus,
              'submissionStatus',
              isA<SubmissionFailure>(),
            ),
          ),
        );
        bloc
          ..add(const UserNameChanged('Alex Morgan'))
          ..add(const UserEmailChanged('alex@example.com'))
          ..add(const UserContactChanged('5551234567'))
          ..add(const CategorySelected('UI Bug'))
          ..add(const BugTitleChanged('Save crash'))
          ..add(const BugDescriptionChanged('Fails on tap save button'))
          ..add(const FeedbackSubmitted());
        await failFuture;

        expect(bloc.state.submissionStatus, isA<SubmissionFailure>());
        expect(await repository.countAll('owner@example.com'), 0);

        mediaService.shouldFailOnSave = false;
        final successFuture = expectLater(
          bloc.stream,
          emitsThrough(
            isA<FeedbackFormState>().having(
              (s) => s.submissionStatus,
              'submissionStatus',
              isA<SubmissionSuccess>(),
            ),
          ),
        );
        bloc.add(const FeedbackSubmitted());
        await successFuture;

        expect(bloc.state.submissionStatus, isA<SubmissionSuccess>());
        final saved = await repository.getAllFeedback('owner@example.com');
        expect(saved.first.category, 'UI Bug');
        expect(saved.first.mediaPaths, hasLength(5));

        final csvText = ExportService().buildCsv(saved);
        expect(csvText, contains('[UI Bug] Save crash'));

        bloc.add(const FeedbackFormReset());
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.entriesToday, 1);
        expect(bloc.state.category, isNull);
        expect(bloc.state.userName, isEmpty);
        expect(bloc.state.submissionStatus, const SubmissionIdle());
      },
    );
  });
}
