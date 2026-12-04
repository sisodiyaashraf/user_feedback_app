import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/responsive_body.dart';
import '../bloc/thank_you_bloc.dart';
import '../bloc/thank_you_event.dart';
import '../bloc/thank_you_state.dart';
import '../widgets/animated_checkmark.dart';

class ThankYouScreen extends StatelessWidget {
  const ThankYouScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.read<ThankYouBloc>().add(const ThankYouRedirectRequested());
        }
      },
      child: Scaffold(
        body: ResponsiveBody(
          centerVertically: true,
          child: BlocConsumer<ThankYouBloc, ThankYouState>(
            listenWhen: (prev, curr) => !prev.shouldRedirect && curr.shouldRedirect,
            listener: (context, state) => context.go(RouteNames.userDetails),
            builder: (context, state) {
              return Card(
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AnimatedCheckmark(),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                            'Thank you!',
                            style: theme.textTheme.headlineMedium,
                            textAlign: TextAlign.center,
                          )
                          .animate()
                          .fadeIn(delay: 60.ms, duration: 300.ms)
                          .slideY(begin: 0.08, end: 0),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                            'Your feedback has been saved locally.',
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          )
                          .animate()
                          .fadeIn(delay: 120.ms, duration: 300.ms)
                          .slideY(begin: 0.08, end: 0),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                            'Returning to start in ${state.secondsRemaining}s...',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                          .animate()
                          .fadeIn(delay: 180.ms, duration: 300.ms),
                      const SizedBox(height: AppSpacing.md),
                      TextButton(
                        onPressed: () => context
                            .read<ThankYouBloc>()
                            .add(const ThankYouRedirectRequested()),
                        child: const Text('Submit another report now'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
