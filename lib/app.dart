import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/service_locator.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/services/auth_service.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/bloc/auth_event.dart';
import 'features/auth/bloc/auth_state.dart';
import 'features/feedback_form/bloc/feedback_form_bloc.dart';
import 'features/feedback_form/bloc/feedback_form_event.dart';

class UserFeedbackApp extends StatefulWidget {
  const UserFeedbackApp({super.key});

  @override
  State<UserFeedbackApp> createState() => _UserFeedbackAppState();
}

class _UserFeedbackAppState extends State<UserFeedbackApp> {
  late final AppRouter _appRouter = AppRouter(authService: sl<AuthService>());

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
        listenWhen: (prev, curr) => curr is Authenticated || curr is Unauthenticated,
        listener: (context, state) {
          context.read<FeedbackFormBloc>().add(const FeedbackFormReset());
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
