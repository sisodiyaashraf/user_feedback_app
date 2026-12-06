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
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_event.dart';

class _FakeAuthService extends AuthService {
  @override
  String? get currentUserEmail => 'owner@example.com';
}

class _FakeDeviceService extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'RMX5110';
}

class _FakeRepo implements FeedbackRepository {
  @override
  Future<int> countAll(String ownerEmail) async => 0;

  @override
  Future<int> countToday(String ownerEmail, {DateTime? now}) async => 0;

  @override
  Future<List<FeedbackEntry>> getAllFeedback(String ownerEmail) async => const [];

  @override
  Future<FeedbackEntry?> getFeedbackById(int id) async => null;

  @override
  Future<int> insertFeedback(FeedbackEntry entry, {List<MediaItem> mediaItems = const []}) async => 1;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> pumpBugScreenWithKeyboard(
    WidgetTester tester, {
    required Size size,
    required double keyboardHeight,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final auth = _FakeAuthService();
    final bloc = FeedbackFormBloc(
      deviceService: _FakeDeviceService(),
      feedbackRepository: _FakeRepo(),
      authService: auth,
      mediaService: MediaService(),
    )..add(const CategorySelected('Crash'));

    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              viewInsets: EdgeInsets.only(bottom: keyboardHeight),
            ),
            child: child!,
          ),
          home: const BugDescriptionScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in [const Size(360, 640), const Size(411, 891)]) {
    testWidgets('description stays above 300px keyboard at ${size.width}x${size.height}', (tester) async {
      await pumpBugScreenWithKeyboard(tester, size: size, keyboardHeight: 300);

      final descField = find.byType(TextField).last;
      await tester.ensureVisible(descField);
      await tester.pumpAndSettle();
      await tester.tap(descField, warnIfMissed: false);
      await tester.pumpAndSettle();

      final lines = List.generate(12, (i) => 'Line ${i + 1}: reproducing crash').join('\n');
      await tester.enterText(descField, lines);
      await tester.pumpAndSettle();

      final rect = tester.getRect(descField);
      final keyboardTop = size.height - 300;
      expect(rect.bottom, lessThanOrEqualTo(keyboardTop + 4));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('BugDescriptionScreen renders with keyboard in landscape 640x360', (tester) async {
    await pumpBugScreenWithKeyboard(tester, size: const Size(640, 360), keyboardHeight: 180);
    final descField = find.byType(TextField).last;
    await tester.ensureVisible(descField);
    await tester.pumpAndSettle();
    await tester.tap(descField, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('typing in title or description does not bounce field vertically', (tester) async {
    await pumpBugScreenWithKeyboard(tester, size: const Size(411, 891), keyboardHeight: 300);
    final titleField = find.byType(TextField).first;
    final descField = find.byType(TextField).last;

    await tester.tap(titleField, warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.enterText(titleField, 'A');
    await tester.pumpAndSettle();
    final titleStartTop = tester.getTopLeft(titleField).dy;

    for (final text in ['Ab', 'Abc', 'Abcd title text']) {
      await tester.enterText(titleField, text);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(titleField).dy, titleStartTop);
    }

    await tester.tap(descField, warnIfMissed: false);
    await tester.pumpAndSettle();
    final descStartTop = tester.getTopLeft(descField).dy;

    for (final text in ['Step 1', 'Step 1 open app', 'Step 1 open app and tap']) {
      await tester.enterText(descField, text);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(descField).dy, descStartTop);
    }
  });
}
