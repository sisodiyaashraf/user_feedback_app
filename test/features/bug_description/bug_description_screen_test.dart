import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:user_feedback_app/core/theme/app_theme.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/repositories/feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/media_service.dart';
import 'package:user_feedback_app/features/bug_description/view/bug_description_screen.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_bloc.dart';

class _FakeAuthService extends AuthService {
  @override
  String? get currentUserEmail => 'owner@example.com';
}

class _FakeDeviceService extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'Pixel 8 (Android 14)';
}

class _FakeRepo implements FeedbackRepository {
  @override
  Future<int> countAll(String ownerEmail) async => 0;
  @override
  Future<int> countToday(String ownerEmail, {DateTime? now}) async => 0;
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
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'BugDescriptionScreen requires category selection to enable Continue',
    (tester) async {
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => FeedbackFormBloc(
            deviceService: _FakeDeviceService(),
            feedbackRepository: _FakeRepo(),
            authService: _FakeAuthService(),
            mediaService: MediaService(),
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            home: const BugDescriptionScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      for (final label in [
        'UI Bug',
        'Crash',
        'Performance',
        'Login',
        'Other',
      ]) {
        expect(find.text(label), findsOneWidget);
      }

      final disabledBtn = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      expect(disabledBtn.onPressed, isNull);

      await tester.tap(find.text('Performance'));
      await tester.pump();

      final enabledBtn = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      expect(enabledBtn.onPressed, isNotNull);
    },
  );
}
