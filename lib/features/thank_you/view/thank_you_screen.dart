import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../data/models/submission_summary.dart';
import '../../feedback_form/bloc/feedback_form_bloc.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';
import '../bloc/thank_you_bloc.dart';
import '../bloc/thank_you_event.dart';
import '../bloc/thank_you_state.dart';
import '../widgets/animated_checkmark.dart';

class ThankYouScreen extends StatefulWidget {
  const ThankYouScreen({super.key, this.summary});

  final SubmissionSummary? summary;

  @override
  State<ThankYouScreen> createState() => _ThankYouScreenState();
}

class _ThankYouScreenState extends State<ThankYouScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bloc = context.read<ThankYouBloc>();
    if (state == AppLifecycleState.paused) {
      bloc.add(const ThankYouAppPaused());
    } else if (state == AppLifecycleState.resumed) {
      bloc.add(const ThankYouAppResumed());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = widget.summary;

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
            listener: (context, state) {
              if (!context.mounted) return;
              AppLogger.nav('-> ${RouteNames.userDetails} (thank-you complete)');
              context.read<FeedbackFormBloc>().add(const FeedbackFormReset());
              context.go(RouteNames.userDetails);
            },
            builder: (context, state) {
              return Card(
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AnimatedCheckmark(),
                      const SizedBox(height: AppSpacing.lg),
                      Text('Thank you!', style: theme.textTheme.headlineMedium)
                          .animate()
                          .fadeIn(delay: 60.ms, duration: 300.ms)
                          .slideY(begin: 0.08, end: 0),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                            summary == null
                                ? 'Your feedback has been saved locally.'
                                : 'Saved #${summary.feedbackId} for ${summary.userName} '
                                      '(${summary.category}, ${summary.mediaCount} media).',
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
