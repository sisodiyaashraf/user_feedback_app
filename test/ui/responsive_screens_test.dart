import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:user_feedback_app/core/theme/app_theme.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/repositories/feedback_repository.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/data/services/biometric_service.dart';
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
  String? get currentUserEmail => 'owner@example.com';
}

class _FakeDeviceService extends DeviceService {
  @override
  Future<String> getDeviceModel() async => 'Google Pixel 8 (Android 14)';
}

class _FakeFeedbackRepository implements FeedbackRepository {
  @override
  Future<int> countAll(String ownerEmail) async => 0;

  @override
  Future<int> countToday(String ownerEmail, {DateTime? now}) async => 0;

  @override
  Future<FeedbackEntry?> getFeedbackById(int id) async => null;

  @override
  Future<List<FeedbackEntry>> getAllFeedback(String ownerEmail) async => const [];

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
    ThemeMode themeMode = ThemeMode.light,
    TextScaler textScaler = TextScaler.noScaling,
    EdgeInsets padding = EdgeInsets.zero,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = FakeViewPadding(
      top: padding.top,
      bottom: padding.bottom,
      left: padding.left,
      right: padding.right,
    );
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetPadding();
    });

    final repo = _FakeFeedbackRepository();
    final authService = _FakeAuthService();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthBloc(authService: authService)),
          BlocProvider(
            create: (_) => FeedbackFormBloc(
              deviceService: _FakeDeviceService(),
              feedbackRepository: repo,
              authService: authService,
              mediaService: MediaService(),
            )..add(const MediaAdded(MediaItem(uri: 'content://media/1', type: MediaType.image))),
          ),
          BlocProvider(
            create: (_) => ExportBloc(
              biometricService: BiometricService(),
              feedbackRepository: repo,
              exportService: ExportService(),
              authService: authService,
            ),
          ),
          BlocProvider(create: (_) => ThankYouBloc()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          ),
          home: screen,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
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

    testWidgets(
      '${screenEntry.key} handles dark mode, 2.0x font scale, and 3-button nav insets at 360x640',
      (tester) async {
        await pumpResponsiveScreen(
          tester,
          size: const Size(360, 640),
          screen: screenEntry.value,
          themeMode: ThemeMode.dark,
          textScaler: const TextScaler.linear(2.0),
          padding: const EdgeInsets.only(top: 32, bottom: 48),
        );
      },
    );
  }
}
