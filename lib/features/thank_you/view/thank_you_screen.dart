import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../data/models/submission_summary.dart';
import '../../feedback_form/bloc/feedback_form_bloc.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';
import '../bloc/thank_you_bloc.dart';
import '../bloc/thank_you_event.dart';
import '../bloc/thank_you_state.dart';
import '../widgets/animated_checkmark.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/thank_you_summary_card.dart';

class ThankYouScreen extends StatefulWidget {
  const ThankYouScreen({super.key, this.summary});

  final SubmissionSummary? summary;

  @override
  State<ThankYouScreen> createState() => _ThankYouScreenState();
}

class _ThankYouScreenState extends State<ThankYouScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final DateTime _submittedAt = DateTime.now();
  late final AnimationController _countdownController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
    value: 1.0,
  );
  bool _countdownStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_countdownStarted) {
      _countdownStarted = true;
      if (!MediaQuery.disableAnimationsOf(context)) {
        _countdownController.reverse(from: 1.0);
      }
    }
  }

  @override
  void dispose() {
    _countdownController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bloc = context.read<ThankYouBloc>();
    if (state == AppLifecycleState.paused) {
      _countdownController.stop();
      bloc.add(const ThankYouAppPaused());
    } else if (state == AppLifecycleState.resumed) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        _countdownController.reverse();
      }
      bloc.add(const ThankYouAppResumed());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = widget.summary;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final timeLabel = DateFormat('hh:mm a').format(_submittedAt);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.read<ThankYouBloc>().add(const ThankYouRedirectRequested());
        }
      },
      child: Scaffold(
        body: BlocConsumer<ThankYouBloc, ThankYouState>(
          listenWhen: (prev, curr) =>
              !prev.shouldRedirect && curr.shouldRedirect,
          listener: (context, state) {
            if (!context.mounted) return;
            AppLogger.nav('-> ${RouteNames.userDetails} (thank-you complete)');
            context.read<FeedbackFormBloc>().add(const FeedbackFormReset());
            context.go(RouteNames.userDetails);
          },
          builder: (context, state) {
            return Stack(
              children: [
                ResponsiveBody(
                  centerVertically: true,
                  child: AppSurfaceCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AnimatedCheckmark(),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                              'Thank you!',
                              style: theme.textTheme.headlineMedium,
                            )
                            .animate(target: disableAnim ? 0 : 1)
                            .fadeIn(delay: 60.ms, duration: 280.ms),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          summary == null
                              ? 'Your feedback has been saved locally.'
                              : 'Saved #${summary.feedbackId} for ${summary.userName}',
                          style: theme.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        if (summary != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          ThankYouSummaryCard(
                            summary: summary,
                            timeLabel: timeLabel,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        ThankYouCountdown(
                          seconds: state.secondsRemaining,
                          animation: _countdownController,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextButton(
                          onPressed: () => context.read<ThankYouBloc>().add(
                            const ThankYouRedirectRequested(),
                          ),
                          child: const Text('Submit another'),
                        ),
                      ],
                    ),
                  ),
                ),
                const Positioned.fill(child: ConfettiBurst()),
              ],
            );
          },
        ),
      ),
    );
  }
}
