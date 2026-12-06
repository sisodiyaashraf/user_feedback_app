import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:user_feedback_app/core/theme/app_theme.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/models/submission_summary.dart';
import 'package:user_feedback_app/data/repositories/feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/biometric_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/export_service.dart';
import 'package:user_feedback_app/data/services/media_service.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_bloc.dart';
import 'package:user_feedback_app/features/bug_description/view/bug_description_screen.dart';
import 'package:user_feedback_app/features/export/bloc/export_bloc.dart';
import 'package:user_feedback_app/features/export/bloc/export_event.dart';
import 'package:user_feedback_app/features/export/view/export_screen.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_bloc.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_event.dart';
import 'package:user_feedback_app/features/media_collection/view/media_collection_screen.dart';
import 'package:user_feedback_app/features/thank_you/bloc/thank_you_bloc.dart';
import 'package:user_feedback_app/features/thank_you/view/thank_you_screen.dart';
import 'package:user_feedback_app/features/user_details/view/user_details_screen.dart';

class _FakeAuthService extends AuthService {
  @override
  String? get currentUserEmail => 'owner@example.com';
}

class _FakeDeviceService extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'Realme RMX5110 (Android 16)';
}

class _FakeFeedbackRepo implements FeedbackRepository {
  @override
  Future<int> countAll(String ownerEmail) async => 3;

  @override
  Future<int> countToday(String ownerEmail, {DateTime? now}) async => 2;

  @override
  Future<FeedbackEntry?> getFeedbackById(int id) async => null;

  @override
  Future<List<FeedbackEntry>> getAllFeedback(String ownerEmail) async =>
      const [];

  @override
  Future<int> insertFeedback(
    FeedbackEntry entry, {
    List<MediaItem> mediaItems = const [],
  }) async => 1;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final cases = <({String name, Size size, ThemeMode mode, TextScaler scale})>[
    (
      name: 'phone_360x640',
      size: const Size(360, 640),
      mode: ThemeMode.light,
      scale: TextScaler.noScaling,
    ),
    (
      name: 'phone_411x891',
      size: const Size(411, 891),
      mode: ThemeMode.light,
      scale: TextScaler.noScaling,
    ),
    (
      name: 'tablet_800x1280',
      size: const Size(800, 1280),
      mode: ThemeMode.light,
      scale: TextScaler.noScaling,
    ),
    (
      name: 'landscape_640x360',
      size: const Size(640, 360),
      mode: ThemeMode.light,
      scale: TextScaler.noScaling,
    ),
    (
      name: 'dark_411x891',
      size: const Size(411, 891),
      mode: ThemeMode.dark,
      scale: TextScaler.noScaling,
    ),
    (
      name: 'scale_1_3_360x640',
      size: const Size(360, 640),
      mode: ThemeMode.light,
      scale: const TextScaler.linear(1.3),
    ),
  ];

  const sampleSummary = SubmissionSummary(
    feedbackId: 7,
    userName: 'Alex Morgan',
    category: 'UI Bug',
    mediaCount: 2,
  );

  final screens = <({String name, Widget child, String expectedText})>[
    (
      name: 'UserDetails',
      child: const UserDetailsScreen(),
      expectedText: 'Entries today: 2',
    ),
    (
      name: 'BugDescription',
      child: const BugDescriptionScreen(),
      expectedText: 'What went wrong?',
    ),
    (
      name: 'MediaCollection',
      child: const MediaCollectionScreen(),
      expectedText: '1/5',
    ),
    (
      name: 'ThankYou',
      child: const ThankYouScreen(summary: sampleSummary),
      expectedText: 'Submit another',
    ),
    (
      name: 'Export',
      child: const ExportScreen(),
      expectedText: 'Verify identity',
    ),
  ];

  for (final s in screens) {
    for (final c in cases) {
      testWidgets('${s.name} renders cleanly at ${c.name}', (tester) async {
        tester.view.physicalSize = c.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeFeedbackRepo();
        final auth = _FakeAuthService();
        final formBloc = FeedbackFormBloc(
          deviceService: _FakeDeviceService(),
          feedbackRepository: repo,
          authService: auth,
          mediaService: MediaService(),
        )..add(const FeedbackFormStarted());

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => AuthBloc(authService: auth)),
              BlocProvider(create: (_) => formBloc),
              BlocProvider(
                create: (_) => ExportBloc(
                  biometricService: BiometricService(),
                  feedbackRepository: repo,
                  exportService: ExportService(),
                  authService: auth,
                )..add(const ExportStarted()),
              ),
              BlocProvider(create: (_) => ThankYouBloc()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: c.mode,
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(ctx).copyWith(textScaler: c.scale),
                child: child!,
              ),
              home: s.child,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        formBloc.add(
          const MediaAdded(
            MediaItem(uri: 'content://media/1', type: MediaType.video),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text(s.expectedText), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
