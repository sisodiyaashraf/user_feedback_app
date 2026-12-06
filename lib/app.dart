import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/service_locator.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_logger.dart';
import 'data/services/auth_service.dart';
import 'data/services/form_draft_service.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/bloc/auth_event.dart';
import 'features/auth/bloc/auth_state.dart';
import 'features/feedback_form/bloc/feedback_form_bloc.dart';
import 'features/feedback_form/bloc/feedback_form_event.dart';
import 'features/feedback_form/bloc/feedback_form_state.dart';

class UserFeedbackApp extends StatefulWidget {
  const UserFeedbackApp({super.key, this.initialRestoredRoute});

  final String? initialRestoredRoute;

  @override
  State<UserFeedbackApp> createState() => _UserFeedbackAppState();
}

class _UserFeedbackAppState extends State<UserFeedbackApp> {
  late final AppRouter _appRouter = AppRouter(
    authService: sl<AuthService>(),
    initialRestoredRoute: widget.initialRestoredRoute,
  );
  late final FeedbackFormBloc _formBloc = sl<FeedbackFormBloc>()
    ..add(const FeedbackFormStarted())
    ..add(const MediaLostDataChecked());
  String? _activeOwnerUid;

  @override
  void initState() {
    super.initState();
    _appRouter.router.routerDelegate.addListener(_syncRouteToFormDraft);
  }

  void _syncRouteToFormDraft() {
    final location = _appRouter.router.routerDelegate.currentConfiguration.uri.path;
    if (FormDraftData.restorableRoutes.contains(location)) {
      _formBloc.add(FormRouteChanged(location));
    }
  }

  @override
  void dispose() {
    _appRouter.router.routerDelegate.removeListener(_syncRouteToFormDraft);
    _formBloc.close();
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) => sl<AuthBloc>()..add(const AuthStarted()),
        ),
        BlocProvider<FeedbackFormBloc>.value(value: _formBloc),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (_formBloc.state.submissionStatus is SubmissionInProgress) {
            AppLogger.auth('ignored form reset while submission in flight');
            return;
          }
          if (state is Unauthenticated && _activeOwnerUid != null) {
            _activeOwnerUid = null;
            _formBloc.add(const FeedbackFormReset());
          } else if (state is Authenticated) {
            final changedAccount =
                _activeOwnerUid != null && _activeOwnerUid != state.user.uid;
            _activeOwnerUid = state.user.uid;
            if (changedAccount) {
              _formBloc.add(const FeedbackFormReset());
            } else {
              _formBloc.add(const FeedbackFormStarted());
            }
          }
        },
        child: MaterialApp.router(
          title: 'Feedback Hub',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.system,
          routerConfig: _appRouter.router,
        ),
      ),
    );
  }
}
