import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/responsive_body.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../widgets/auth_logo_header.dart';
import '../widgets/google_sign_in_button.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ResponsiveBody(
        centerVertically: true,
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            if (!context.mounted) return;
            if (state is Authenticated) {
              AppLogger.nav('-> ${RouteNames.userDetails} (auth)');
              context.go(RouteNames.userDetails);
            } else if (state is AuthFailure) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(state.message)));
            }
          },
          builder: (context, state) {
            final isLoading = state is AuthLoading;
            return Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AuthLogoHeader(),
                    const SizedBox(height: AppSpacing.xl),
                    GoogleSignInButton(
                          isLoading: isLoading,
                          onPressed: () => context
                              .read<AuthBloc>()
                              .add(const GoogleSignInRequested()),
                        )
                        .animate()
                        .fadeIn(delay: 180.ms, duration: 300.ms)
                        .slideY(begin: 0.08, end: 0),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                          'Only the signed-in device owner can access and export reports.',
                          style: Theme.of(context).textTheme.labelMedium,
                          textAlign: TextAlign.center,
                        )
                        .animate()
                        .fadeIn(delay: 240.ms, duration: 300.ms)
                        .slideY(begin: 0.08, end: 0),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
