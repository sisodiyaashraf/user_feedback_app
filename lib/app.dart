import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/service_locator.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_logger.dart';
import 'data/services/auth_service.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/bloc/auth_event.dart';
import 'features/auth/bloc/auth_state.dart';
import 'features/feedback_form/bloc/feedback_form_bloc.dart';
import 'features/feedback_form/bloc/feedback_form_event.dart';
import 'features/feedback_form/bloc/feedback_form_state.dart';

class UserFeedbackApp extends StatefulWidget {
  const UserFeedbackApp({super.key});

  @override
  State<UserFeedbackApp> createState() => _UserFeedbackAppState();
}

class _UserFeedbackAppState extends State<UserFeedbackApp> {
  late final AppRouter _appRouter = AppRouter(authService: sl<AuthService>());
  String? _activeOwnerUid;

  @override
  void dispose() {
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
        BlocProvider<FeedbackFormBloc>(
          create: (_) =>
              sl<FeedbackFormBloc>()..add(const FeedbackFormStarted()),
        ),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          final formBloc = context.read<FeedbackFormBloc>();
          if (formBloc.state.submissionStatus is SubmissionInProgress) {
            AppLogger.auth('ignored form reset while submission in flight');
            return;
          }
          if (state is Unauthenticated && _activeOwnerUid != null) {
            _activeOwnerUid = null;
            formBloc.add(const FeedbackFormReset());
          } else if (state is Authenticated) {
            final changedAccount =
                _activeOwnerUid != null && _activeOwnerUid != state.user.uid;
            _activeOwnerUid = state.user.uid;
            if (changedAccount) {
              formBloc.add(const FeedbackFormReset());
            } else {
              formBloc.add(const FeedbackFormStarted());
            }
          }
        },
        child: MaterialApp.router(
          title: 'User Feedback',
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
