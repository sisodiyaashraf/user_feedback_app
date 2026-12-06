import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:user_feedback_app/core/theme/app_theme.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_bloc.dart';
import 'package:user_feedback_app/features/auth/view/auth_screen.dart';
import 'package:user_feedback_app/features/auth/widgets/google_sign_in_button.dart';
import 'package:user_feedback_app/features/auth/widgets/login_error_banner.dart';

class _FakeAuthService extends AuthService {
  _FakeAuthService({this.onSignIn});

  Future<User?> Function()? onSignIn;
  int signInCalls = 0;

  @override
  User? get currentUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  Future<User?> signInWithGoogle() async {
    signInCalls++;
    if (onSignIn != null) return onSignIn!();
    return null;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> pumpLogin(
    WidgetTester tester, {
    required Size size,
    required AuthService authService,
    ThemeMode themeMode = ThemeMode.light,
    TextScaler textScaler = TextScaler.noScaling,
    bool disableAnimations = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthBloc(authService: authService),
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: textScaler,
              disableAnimations: disableAnimations,
            ),
            child: child!,
          ),
          home: const AuthScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  final matrix = <({String name, Size size, ThemeMode mode, TextScaler scale})>[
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
      name: 'landscape_1280x800',
      size: const Size(1280, 800),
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

  for (final c in matrix) {
    testWidgets('renders cleanly at ${c.name}', (tester) async {
      await pumpLogin(
        tester,
        size: c.size,
        authService: _FakeAuthService(),
        themeMode: c.mode,
        textScaler: c.scale,
      );
      expect(find.text('Feedback Hub'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('renders cleanly when disableAnimations is true', (tester) async {
    await pumpLogin(
      tester,
      size: const Size(360, 640),
      authService: _FakeAuthService(),
      disableAnimations: true,
    );
    expect(find.byType(GoogleSignInButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'tapping button dispatches sign-in once and disables while loading',
    (tester) async {
      final completer = Completer<User?>();
      final service = _FakeAuthService(onSignIn: () => completer.future);

      await pumpLogin(tester, size: const Size(411, 891), authService: service);

      await tester.tap(find.byType(GoogleSignInButton));
      await tester.pump();
      expect(service.signInCalls, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.byType(GoogleSignInButton));
      await tester.pump();
      expect(service.signInCalls, 1);

      completer.complete(null);
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.byType(LoginErrorBanner), findsOneWidget);
    },
  );

  testWidgets(
    'AuthFailure shows inline error banner and auto-dismisses after 4s',
    (tester) async {
      final service = _FakeAuthService(
        onSignIn: () async => throw AuthException('Google sign-in failed'),
      );

      await pumpLogin(tester, size: const Size(411, 891), authService: service);

      await tester.tap(find.byType(GoogleSignInButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Google sign-in failed'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Google sign-in failed'), findsNothing);
    },
  );
}
