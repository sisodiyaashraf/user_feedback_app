import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../data/services/auth_service.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/auth/bloc/auth_event.dart';
import '../../features/auth/view/auth_screen.dart';
import '../../features/bug_description/bloc/bug_description_bloc.dart';
import '../../features/bug_description/view/bug_description_screen.dart';
import '../../features/media_collection/bloc/media_collection_bloc.dart';
import '../../features/media_collection/view/media_collection_screen.dart';
import '../../features/thank_you/bloc/thank_you_bloc.dart';
import '../../features/thank_you/bloc/thank_you_event.dart';
import '../../features/thank_you/view/thank_you_screen.dart';
import '../../features/user_details/bloc/user_details_bloc.dart';
import '../../features/user_details/bloc/user_details_event.dart';
import '../../features/user_details/view/user_details_screen.dart';
import '../constants/route_names.dart';
import '../di/service_locator.dart';
import 'page_transitions.dart';

class AppRouter {
  AppRouter({required AuthService authService}) : _authService = authService;

  final AuthService _authService;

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
        return RouteNames.login;
      }
      if (isSignedIn && isLoginRoute) {
        return RouteNames.userDetails;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: RouteNames.login,
        pageBuilder: (context, state) => buildFadeSlidePage(
          state: state,
          child: BlocProvider(
            create: (_) => sl<AuthBloc>()..add(const AuthStatusChecked()),
            child: const AuthScreen(),
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.userDetails,
        pageBuilder: (context, state) => buildFadeSlidePage(
          state: state,
          child: BlocProvider(
            create: (_) =>
                sl<UserDetailsBloc>()..add(const UserDetailsInitialized()),
            child: const UserDetailsScreen(),
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.bugDescription,
        pageBuilder: (context, state) => buildFadeSlidePage(
          state: state,
          child: BlocProvider(
            create: (_) => sl<BugDescriptionBloc>(),
            child: const BugDescriptionScreen(),
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.media,
        pageBuilder: (context, state) => buildFadeSlidePage(
          state: state,
          child: BlocProvider(
            create: (_) => sl<MediaCollectionBloc>(),
            child: const MediaCollectionScreen(),
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.thankYou,
        pageBuilder: (context, state) => buildFadeSlidePage(
          state: state,
          child: BlocProvider(
            create: (_) => sl<ThankYouBloc>()..add(const ThankYouLoaded()),
            child: const ThankYouScreen(),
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
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
