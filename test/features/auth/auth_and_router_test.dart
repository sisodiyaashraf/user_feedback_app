import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:user_feedback_app/core/constants/route_names.dart';
import 'package:user_feedback_app/core/theme/app_theme.dart';
import 'package:user_feedback_app/core/router/app_router.dart';
import 'package:user_feedback_app/data/services/auth_service.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_bloc.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_event.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_state.dart';

class _FakeUser extends Fake implements User {
  _FakeUser(this.uid, this.email);
  @override
  final String uid;
  @override
  final String? email;
}

class _FakeAuthService extends AuthService {
  final StreamController<User?> controller =
      StreamController<User?>.broadcast();
  User? signedInUser;
  Object? signInError;
  bool cancelSignIn = false;

  @override
  bool get isSignedIn => signedInUser != null;

  @override
  User? get currentUser => signedInUser;

  @override
  String? get currentUserEmail => signedInUser?.email;

  @override
  Stream<User?> get authStateChanges => controller.stream;

  @override
  Future<User?> signInWithGoogle() async {
    if (signInError != null) throw signInError!;
    if (cancelSignIn) return null;
    signedInUser = _FakeUser('uid_1', 'owner@example.com');
    controller.add(signedInUser);
    return signedInUser;
  }

  @override
  Future<void> signOut() async {
    signedInUser = null;
    controller.add(null);
  }
}

void main() {
  group('AuthBloc & Router Guard', () {
    late _FakeAuthService authService;
    late AuthBloc authBloc;

    setUp(() {
      authService = _FakeAuthService();
      authBloc = AuthBloc(authService: authService);
    });

    tearDown(() async {
      await authBloc.close();
      await authService.controller.close();
    });

    test('restores existing session on AuthStarted', () async {
      authService.signedInUser = _FakeUser('uid_1', 'owner@example.com');
      authBloc.add(const AuthStarted());
      await Future<void>.delayed(Duration.zero);
      expect(authBloc.state, isA<Authenticated>());
    });

    test(
      'handles Google sign-in success, cancel, network failure, and sign-out',
      () async {
        authService.cancelSignIn = true;
        authBloc.add(const GoogleSignInRequested());
        await Future<void>.delayed(Duration.zero);
        expect(authBloc.state, const Unauthenticated());

        authService
          ..cancelSignIn = false
          ..signInError = const AuthException('Network error');
        authBloc.add(const GoogleSignInRequested());
        await Future<void>.delayed(Duration.zero);
        expect(authBloc.state, const AuthFailure('Network error'));

        authService.signInError = null;
        authBloc.add(const GoogleSignInRequested());
        await Future<void>.delayed(Duration.zero);
        expect(authBloc.state, isA<Authenticated>());

        authBloc.add(const SignOutRequested());
        await Future<void>.delayed(Duration.zero);
        expect(authBloc.state, const Unauthenticated());
      },
    );

    test('GoRouterRefreshStream ignores same-UID token refreshes', () async {
      final refreshStream = GoRouterRefreshStream(authService.authStateChanges);
      var notifications = 0;
      refreshStream.addListener(() => notifications += 1);

      final user = _FakeUser('uid_1', 'owner@example.com');
      authService.controller.add(user);
      authService.controller.add(user);
      await Future<void>.delayed(Duration.zero);

      expect(notifications, 1);

      authService.controller.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(notifications, 2);

      refreshStream.dispose();
    });

    test('AppRouter redirects unauthenticated users to /login', () {
      final appRouter = AppRouter(authService: authService);
      expect(
        appRouter.router.routeInformationProvider.value.uri.path,
        RouteNames.login,
      );
      appRouter.dispose();
    });

    testWidgets('AppRouter blocks signed-out deep links to protected routes', (
      tester,
    ) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      final appRouter = AppRouter(authService: authService);

      await tester.pumpWidget(
        BlocProvider.value(
          value: authBloc,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: appRouter.router,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      for (final target in [
        RouteNames.userDetails,
        RouteNames.bugDescription,
        RouteNames.media,
        RouteNames.thankYou,
        RouteNames.export,
      ]) {
        appRouter.router.go(target);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          appRouter.router.state.matchedLocation,
          RouteNames.login,
          reason: 'Blocked $target',
        );
      }

      await tester.pumpWidget(const SizedBox.shrink());
      appRouter.dispose();
    });
  });
}
