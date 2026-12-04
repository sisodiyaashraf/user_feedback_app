import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sqflite/sqflite.dart';
import 'package:user_feedback_app/core/theme/app_theme.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/biometric_service.dart';
import 'package:user_feedback_app/data/services/database_service.dart';
import 'package:user_feedback_app/data/services/device_service.dart';
import 'package:user_feedback_app/data/services/export_service.dart';
import 'package:user_feedback_app/data/services/media_service.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_bloc.dart';
import 'package:user_feedback_app/features/auth/view/auth_screen.dart';
import 'package:user_feedback_app/features/bug_description/view/bug_description_screen.dart';
import 'package:user_feedback_app/features/export/bloc/export_bloc.dart';
import 'package:user_feedback_app/features/export/view/export_screen.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_bloc.dart';
import 'package:user_feedback_app/features/feedback_form/bloc/feedback_form_event.dart';
import 'package:user_feedback_app/features/media_collection/view/media_collection_screen.dart';
import 'package:user_feedback_app/features/thank_you/bloc/thank_you_bloc.dart';
import 'package:user_feedback_app/features/thank_you/view/thank_you_screen.dart';
import 'package:user_feedback_app/features/user_details/view/user_details_screen.dart';

class _FakeAuthService extends AuthService {
  @override
  User? get currentUser => null;
  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();
}

class _FakeDeviceService extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'Google Pixel 8 (Android 14)';
}

class _FakeDatabaseService implements DatabaseService {
  @override
  Future<void> close() async {}

  @override
  Future<Database> get database => throw UnimplementedError();

  @override
  Future<List<FeedbackEntry>> getAllFeedback() async => const [];

  @override
  Future<int> getCount() async => 0;

  @override
  Future<List<MediaItem>> getMediaForFeedback(int feedbackId) async => const [];

  @override
  Future<int> insertFeedback(
    FeedbackEntry entry, {
    List<MediaItem> mediaItems = const [],
  }) async => 1;

  @override
  bool get isInitialized => true;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const viewports = <String, Size>{
    'small_360x640': Size(360, 640),
    'small_landscape_640x360': Size(640, 360),
    'normal_412x915': Size(412, 915),
    'large_480x960': Size(480, 960),
    'tablet_800x1280': Size(800, 1280),
    'tablet_landscape_1280x800': Size(1280, 800),
  };

  Future<void> pumpResponsiveScreen(
    WidgetTester tester, {
    required Size size,
    required Widget screen,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final db = _FakeDatabaseService();
    final authBloc = AuthBloc(authService: _FakeAuthService());
    final formBloc = FeedbackFormBloc(
      deviceService: _FakeDeviceService(),
      databaseService: db,
      authService: _FakeAuthService(),
      mediaService: MediaService(),
    )..add(const MediaAdded(
        MediaItem(uri: 'content://media/1', type: MediaType.image),
      ));
    final exportBloc = ExportBloc(
      biometricService: BiometricService(),
      databaseService: db,
      exportService: ExportService(),
    );
    final thankYouBloc = ThankYouBloc();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: authBloc),
          BlocProvider.value(value: formBloc),
          BlocProvider.value(value: exportBloc),
          BlocProvider.value(value: thankYouBloc),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          home: screen,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);

    await thankYouBloc.close();
    await exportBloc.close();
    await formBloc.close();
    await authBloc.close();
  }

  final screens = <String, Widget>{
    'AuthScreen': const AuthScreen(),
    'UserDetailsScreen': const UserDetailsScreen(),
    'BugDescriptionScreen': const BugDescriptionScreen(),
    'MediaCollectionScreen': const MediaCollectionScreen(),
    'ThankYouScreen': const ThankYouScreen(),
    'ExportScreen': const ExportScreen(),
  };

  for (final screenEntry in screens.entries) {
    for (final viewportEntry in viewports.entries) {
      testWidgets(
        '${screenEntry.key} renders without overflow at ${viewportEntry.key}',
        (tester) async {
          await pumpResponsiveScreen(
            tester,
            size: viewportEntry.value,
            screen: screenEntry.value,
          );
        },
      );
    }
  }
}
