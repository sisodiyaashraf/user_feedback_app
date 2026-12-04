import 'package:flutter/material.dart';

import 'core/di/service_locator.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/services/auth_service.dart';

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
    return MaterialApp.router(
      title: 'User Feedback',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: _appRouter.router,
    );
  }
}
