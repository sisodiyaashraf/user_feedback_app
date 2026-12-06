import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:user_feedback_app/core/constants/route_names.dart';
import 'package:user_feedback_app/core/theme/app_theme.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/models/submission_summary.dart';
import 'package:user_feedback_app/data/repositories/feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/media_service.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_bloc.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_event.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_state.dart';
import 'package:user_feedback_app/features/media_collection/view/media_collection_screen.dart';
import 'package:user_feedback_app/features/thank_you/bloc/thank_you_bloc.dart';
import 'package:user_feedback_app/features/thank_you/bloc/thank_you_event.dart';
import 'package:user_feedback_app/features/thank_you/view/thank_you_screen.dart';
import 'package:user_feedback_app/features/user_details/view/user_details_screen.dart';

class _FakeAuthService extends AuthService {
  @override
  String? get currentUserEmail => 'owner@example.com';
}

class _FakeDeviceService extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'Pixel 8 (Android 14)';
}

class _FakeMediaService extends MediaService {
  MediaItem? nextPicked;
  bool throwOnPick = false;

  @override
  Future<MediaItem?> pickImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    if (throwOnPick) throw Exception('Permission denied');
    return nextPicked;
  }

  @override
  Future<MediaItem> saveToPublicDownloads(
    MediaItem item, {
    int index = 0,
    void Function(double progress)? onProgress,
  }) async => MediaItem(
    uri: 'content://downloads/feedback_$index.jpg',
    type: item.type,
  );
}

class _TestRepository implements FeedbackRepository {
  bool shouldFail = false;
  final Map<int, FeedbackEntry> entries = {};

  @override
  Future<int> countAll(String ownerEmail) async => entries.length;

  @override
  Future<int> countToday(String ownerEmail, {DateTime? now}) async =>
      entries.length;

  @override
  Future<FeedbackEntry?> getFeedbackById(int id) async => entries[id];

  @override
  Future<List<FeedbackEntry>> getAllFeedback(String ownerEmail) async =>
      entries.values.toList();

  @override
  Future<int> insertFeedback(
    FeedbackEntry entry, {
    List<MediaItem> mediaItems = const [],
  }) async {
    if (shouldFail) throw Exception('SQLite write failed');
    final id = entries.length + 1;
    entries[id] = entry.copyWith(id: id);
    return id;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('ten consecutive submissions all navigate to ThankYouScreen', (
    tester,
  ) async {
    final repo = _TestRepository();
    final media = _FakeMediaService();
    final formBloc = FeedbackFormBloc(
      deviceService: _FakeDeviceService(),
      feedbackRepository: repo,
      authService: _FakeAuthService(),
      mediaService: media,
    );

    final router = GoRouter(
      initialLocation: RouteNames.media,
      routes: [
        GoRoute(
          path: RouteNames.userDetails,
          builder: (_, _) => const UserDetailsScreen(),
        ),
        GoRoute(
          path: RouteNames.media,
          builder: (_, _) => const MediaCollectionScreen(),
        ),
        GoRoute(
          path: RouteNames.thankYou,
          builder: (_, state) => BlocProvider(
            create: (_) => ThankYouBloc()..add(const ThankYouStarted()),
            child: ThankYouScreen(summary: state.extra as SubmissionSummary?),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => formBloc,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );

    for (var i = 1; i <= 10; i++) {
      router.go(RouteNames.media);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      formBloc
        ..add(UserNameChanged('User $i'))
        ..add(const UserEmailChanged('user@example.com'))
        ..add(const UserContactChanged('5551234567'))
        ..add(const CategorySelected('UI Bug'))
        ..add(BugTitleChanged('Bug $i'))
        ..add(
          const BugDescriptionChanged('Description with enough characters.'),
        )
        ..add(const FeedbackSubmitted());

      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.text('Thank you!'),
        findsOneWidget,
        reason: 'Failed on iteration $i',
      );
      expect(find.textContaining('Saved #$i for User $i'), findsOneWidget);

      await tester.tap(find.text('Submit another'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Tell us who is reporting'), findsOneWidget);
    }

    expect(repo.entries.length, 10);
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
  });

  test('DB failure preserves data and subsequent retry succeeds', () async {
    final repo = _TestRepository()..shouldFail = true;
    final media = _FakeMediaService();
    final bloc =
        FeedbackFormBloc(
            deviceService: _FakeDeviceService(),
            feedbackRepository: repo,
            authService: _FakeAuthService(),
            mediaService: media,
          )
          ..add(const UserNameChanged('Alex'))
          ..add(const UserEmailChanged('alex@example.com'))
          ..add(const UserContactChanged('5551234567'))
          ..add(const CategorySelected('Login'))
          ..add(const BugTitleChanged('Sign-in error'))
          ..add(const BugDescriptionChanged('Sign-in fails on retry test.'))
          ..add(
            const MediaAdded(
              MediaItem(uri: '/tmp/a.jpg', type: MediaType.image),
            ),
          )
          ..add(const FeedbackSubmitted());

    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(bloc.state.submissionStatus, isA<SubmissionFailure>());
    expect(bloc.state.userName, 'Alex');
    expect(bloc.state.category, 'Login');
    expect(bloc.state.mediaItems, hasLength(1));

    repo.shouldFail = false;
    bloc.add(const FeedbackSubmitted());
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(bloc.state.submissionStatus, isA<SubmissionSuccess>());
    expect(repo.entries, hasLength(1));
    await bloc.close();
  });

  test(
    'handles media picker cancel and permission failure gracefully',
    () async {
      final repo = _TestRepository();
      final media = _FakeMediaService();
      final bloc = FeedbackFormBloc(
        deviceService: _FakeDeviceService(),
        feedbackRepository: repo,
        authService: _FakeAuthService(),
        mediaService: media,
      );

      media.nextPicked = null;
      bloc.add(const MediaPickRequested(MediaPickKind.galleryImage));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.mediaItems, isEmpty);
      expect(bloc.state.mediaPickError, isNull);

      media.throwOnPick = true;
      bloc.add(const MediaPickRequested(MediaPickKind.cameraImage));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.mediaPickError, isNotNull);
      await bloc.close();
    },
  );
}
