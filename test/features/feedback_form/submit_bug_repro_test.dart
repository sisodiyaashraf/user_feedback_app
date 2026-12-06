import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:user_feedback_app/core/constants/route_names.dart';
import 'package:user_feedback_app/core/theme/app_theme.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/models/submission_summary.dart';
import 'package:user_feedback_app/data/repositories/feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/media_service.dart';
import 'package:user_feedback_app/features/bug_description/view/bug_description_screen.dart';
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

class _SlowFakeRepository implements FeedbackRepository {
  final Map<int, FeedbackEntry> _entries = {};

  int get insertCount => _entries.length;

  @override
  Future<int> countAll(String ownerEmail) async => _entries.length;

  @override
  Future<int> countToday(String ownerEmail, {DateTime? now}) async =>
      _entries.length;

  @override
  Future<FeedbackEntry?> getFeedbackById(int id) async => _entries[id];

  @override
  Future<List<FeedbackEntry>> getAllFeedback(String ownerEmail) async =>
      _entries.values.toList();

  @override
  Future<int> insertFeedback(
    FeedbackEntry entry, {
    List<MediaItem> mediaItems = const [],
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final id = _entries.length + 1;
    _entries[id] = entry.copyWith(id: id);
    return id;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test(
    'repro 1 fixed: double FeedbackSubmitted inserts exactly one row',
    () async {
      final repo = _SlowFakeRepository();
      final bloc =
          FeedbackFormBloc(
              deviceService: _FakeDeviceService(),
              feedbackRepository: repo,
              authService: _FakeAuthService(),
              mediaService: MediaService(),
            )
            ..add(const UserNameChanged('Alex'))
            ..add(const UserEmailChanged('alex@example.com'))
            ..add(const UserContactChanged('5551234567'))
            ..add(const CategorySelected('Crash'))
            ..add(const BugTitleChanged('Crash bug'))
            ..add(
              const BugDescriptionChanged('App crashes when tapping Save.'),
            );

      bloc
        ..add(const FeedbackSubmitted())
        ..add(const FeedbackSubmitted());

      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(repo.insertCount, 1);
      expect(bloc.state.submissionStatus, isA<SubmissionSuccess>());
      await bloc.close();
    },
  );

  test(
    'repro 2 fixed: reset during slow submit is ignored and preserves success',
    () async {
      final repo = _SlowFakeRepository();
      final bloc =
          FeedbackFormBloc(
              deviceService: _FakeDeviceService(),
              feedbackRepository: repo,
              authService: _FakeAuthService(),
              mediaService: MediaService(),
            )
            ..add(const UserNameChanged('Alex'))
            ..add(const UserEmailChanged('alex@example.com'))
            ..add(const UserContactChanged('5551234567'))
            ..add(const CategorySelected('Crash'))
            ..add(const BugTitleChanged('Crash bug'))
            ..add(
              const BugDescriptionChanged('App crashes when tapping Save.'),
            );

      bloc.add(const FeedbackSubmitted());
      await Future<void>.delayed(const Duration(milliseconds: 10));
      bloc.add(const FeedbackFormReset());
      await Future<void>.delayed(const Duration(milliseconds: 150));

      expect(bloc.state.submissionStatus, isA<SubmissionSuccess>());
      expect(bloc.state.userName, 'Alex');
      await bloc.close();
    },
  );

  testWidgets(
    'repro 3 fixed: full flow submit lands on ThankYouScreen reliably',
    (tester) async {
      final repo = _SlowFakeRepository();
      final formBloc = FeedbackFormBloc(
        deviceService: _FakeDeviceService(),
        feedbackRepository: repo,
        authService: _FakeAuthService(),
        mediaService: MediaService(),
      );

      final router = GoRouter(
        initialLocation: RouteNames.userDetails,
        routes: [
          GoRoute(
            path: RouteNames.userDetails,
            builder: (_, _) => const UserDetailsScreen(),
          ),
          GoRoute(
            path: RouteNames.bugDescription,
            builder: (_, _) => const BugDescriptionScreen(),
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
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      formBloc
        ..add(const UserNameChanged('Alex Morgan'))
        ..add(const UserEmailChanged('alex@example.com'))
        ..add(const UserContactChanged('5551234567'))
        ..add(const UserDetailsSubmitted());
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      formBloc
        ..add(const CategorySelected('Crash'))
        ..add(const BugTitleChanged('Crash bug'))
        ..add(const BugDescriptionChanged('App crashes when tapping Save.'))
        ..add(const BugDescriptionSubmitted());
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Submit Feedback'), findsOneWidget);
      formBloc.add(const FeedbackSubmitted());
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Thank you!'), findsOneWidget);
      expect(find.textContaining('Saved #1 for Alex Morgan'), findsOneWidget);

      await tester.tap(find.text('Submit another'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Tell us who is reporting'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
    },
  );
}
