import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/submission_summary.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/form_draft_service.dart';
import '../../features/auth/view/auth_screen.dart';
import '../../features/bug_description/view/bug_description_screen.dart';
import '../../features/export/bloc/export_bloc.dart';
import '../../features/export/bloc/export_event.dart';
import '../../features/export/view/export_screen.dart';
import '../../features/media_collection/view/media_collection_screen.dart';
import '../../features/thank_you/bloc/thank_you_bloc.dart';
import '../../features/thank_you/bloc/thank_you_event.dart';
import '../../features/thank_you/view/thank_you_screen.dart';
import '../../features/user_details/view/user_details_screen.dart';
import '../constants/route_names.dart';
import '../di/service_locator.dart';
import '../utils/app_logger.dart';
import 'page_transitions.dart';

class AppRouter {
  AppRouter({
    required AuthService authService,
    String? initialRestoredRoute,
  }) : _authService = authService,
       _pendingRestoredRoute = FormDraftData.restorableRoutes.contains(
         initialRestoredRoute,
       )
           ? initialRestoredRoute
           : null;

  final AuthService _authService;
  String? _pendingRestoredRoute;

  late final GoRouterRefreshStream _refreshStream = GoRouterRefreshStream(
    _authService.authStateChanges,
  );

  late final GoRouter router = GoRouter(
    initialLocation: RouteNames.login,
    refreshListenable: _refreshStream,
    redirect: (context, state) {
      final isSignedIn = _authService.isSignedIn;
      final isLoginRoute = state.matchedLocation == RouteNames.login;

      if (!isSignedIn && !isLoginRoute) {
        _pendingRestoredRoute = null;
        AppLogger.nav('redirect -> ${RouteNames.login} (unauthenticated)');
        return RouteNames.login;
      }
      if (isSignedIn && isLoginRoute) {
        final restored = _pendingRestoredRoute;
        _pendingRestoredRoute = null;
        if (restored != null && restored != RouteNames.userDetails) {
          AppLogger.nav('route restored -> $restored');
          return restored;
        }
        AppLogger.nav('redirect -> ${RouteNames.userDetails} (authenticated)');
        return RouteNames.userDetails;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: RouteNames.login,
        pageBuilder: (context, state) =>
            buildFadeSlidePage(state: state, child: const AuthScreen()),
      ),
      GoRoute(
        path: RouteNames.userDetails,
        pageBuilder: (context, state) =>
            buildFadeSlidePage(state: state, child: const UserDetailsScreen()),
      ),
      GoRoute(
        path: RouteNames.bugDescription,
        pageBuilder: (context, state) => buildFadeSlidePage(
          state: state,
          child: const BugDescriptionScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.media,
        pageBuilder: (context, state) => buildFadeSlidePage(
          state: state,
          child: const MediaCollectionScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.thankYou,
        pageBuilder: (context, state) {
          final extra = state.extra;
          final summary = extra is SubmissionSummary ? extra : null;
          return buildFadeSlidePage(
            state: state,
            child: BlocProvider(
              create: (_) => sl<ThankYouBloc>()..add(const ThankYouStarted()),
              child: ThankYouScreen(summary: summary),
            ),
          );
        },
      ),
      GoRoute(
        path: RouteNames.export,
        pageBuilder: (context, state) => buildFadeSlidePage(
          state: state,
          child: BlocProvider(
            create: (_) => sl<ExportBloc>()..add(const ExportStarted()),
            child: const ExportScreen(),
          ),
        ),
      ),
    ],
  );

  void dispose() {
    _refreshStream.dispose();
    router.dispose();
  }
}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<User?> stream) {
    _subscription = stream
        .map((user) => user?.uid)
        .distinct()
        .listen((_) => notifyListeners());
  }

  late final StreamSubscription<String?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
