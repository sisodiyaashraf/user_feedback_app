import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:user_feedback_app/core/theme/app_theme.dart';
import 'package:user_feedback_app/data/models/biometric_auth_result.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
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
import 'package:user_feedback_app/features/export/widgets/export_bottom_sheet.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_bloc.dart';
import 'package:user_feedback_app/features/media_collection/view/media_collection_screen.dart';
import 'package:user_feedback_app/features/user_details/widgets/owner_app_bar_menu.dart';

class _TestAuth extends AuthService {
  @override
  String? get currentUserEmail => 'owner@example.com';
}

class _TestRepo implements FeedbackRepository {
  @override
  Future<int> countAll(String ownerEmail) async => 1;
  @override
  Future<int> countToday(String ownerEmail, {DateTime? now}) async => 1;
  @override
  Future<FeedbackEntry?> getFeedbackById(int id) async => null;
  @override
  Future<List<FeedbackEntry>> getAllFeedback(String ownerEmail) async => [
    FeedbackEntry(
      id: 1,
      ownerEmail: ownerEmail,
      userName: 'Alex',
      userEmail: 'alex@example.com',
      userContact: '5551234567',
      category: 'Crash',
      bugTitle: 'Crash bug',
      deviceModel: 'RMX5110',
      description: 'Crashes when saving.',
      createdAt: DateTime(2026, 12, 5, 10, 0),
    ),
  ];
  @override
  Future<int> insertFeedback(
    FeedbackEntry entry, {
    List<MediaItem> mediaItems = const [],
  }) async => 1;
}

class _SuccessBiometric extends BiometricService {
  @override
  Future<BiometricAuthResult> authenticate({
    String reason = 'Authenticate',
  }) async => const BiometricAuthResult.success();
}

class _TestExportService extends ExportService {
  @override
  Future<String> exportFeedbackToCsv(
    List<FeedbackEntry> entries, {
    DateTime? timestamp,
  }) async =>
      '/storage/emulated/0/Download/UserFeedback/feedback_export_20261205.csv';
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets(
    'OwnerAppBarMenu opens profile sheet with inline sign-out confirm',
    (tester) async {
      tester.view.physicalSize = const Size(411, 891);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        BlocProvider(
          create: (_) => AuthBloc(authService: _TestAuth()),
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(appBar: AppBar(actions: const [OwnerAppBarMenu()])),
          ),
        ),
      );
      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      expect(find.text('Export data'), findsOneWidget);

      await tester.ensureVisible(find.text('Sign out'));
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign out of this device?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Export data'), findsOneWidget);
    },
  );

  testWidgets('BugDescription tips hint collapses once typing starts', (
    tester,
  ) async {
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => FeedbackFormBloc(
          deviceService: DeviceService(),
          feedbackRepository: _TestRepo(),
          authService: _TestAuth(),
          mediaService: MediaService(),
        ),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const BugDescriptionScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.text('Mention steps to reproduce, expected vs actual result'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).first, 'Crash on tap');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AnimatedCrossFade), findsOneWidget);
    final crossFade = tester.widget<AnimatedCrossFade>(
      find.byType(AnimatedCrossFade),
    );
    expect(crossFade.crossFadeState, CrossFadeState.showSecond);
  });

  testWidgets(
    'MediaCollection dashed card opens sheet with Camera, Gallery, Video',
    (tester) async {
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => FeedbackFormBloc(
            deviceService: DeviceService(),
            feedbackRepository: _TestRepo(),
            authService: _TestAuth(),
            mediaService: MediaService(),
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            home: const MediaCollectionScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Tap to attach photo or video'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('Gallery'), findsOneWidget);
      expect(find.text('Video'), findsOneWidget);
    },
  );

  testWidgets(
    'Export bottom sheet shows steps, success filename, Downloads path, and Copy path',
    (tester) async {
      tester.view.physicalSize = const Size(411, 891);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        BlocProvider(
          create: (_) => ExportBloc(
            biometricService: _SuccessBiometric(),
            feedbackRepository: _TestRepo(),
            exportService: _TestExportService(),
            authService: _TestAuth(),
          )..add(const ExportStarted()),
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () => showExportBottomSheet(ctx),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Verify identity'), findsOneWidget);

      await tester.ensureVisible(find.text('Export to CSV'));
      await tester.tap(find.text('Export to CSV'));
      await tester.pumpAndSettle();
      expect(find.text('feedback_export_20261205.csv'), findsOneWidget);
      expect(find.text('Saved to Downloads/UserFeedback'), findsOneWidget);
      expect(find.text('Copy path'), findsOneWidget);
    },
  );
}
