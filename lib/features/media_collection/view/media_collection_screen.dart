import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/animated_primary_button.dart';
import '../../../core/widgets/inline_error_banner.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../core/widgets/step_progress_bar.dart';
import '../../feedback_form/bloc/feedback_form_bloc.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';
import '../../feedback_form/bloc/feedback_form_state.dart';
import '../widgets/media_picker_actions.dart';
import '../widgets/media_preview_grid.dart';

class MediaCollectionScreen extends StatelessWidget {
  const MediaCollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<FeedbackFormBloc, FeedbackFormState>(
      listener: (context, state) {
        if (state.submissionStatus == FeedbackSubmissionStatus.success) {
          HapticFeedback.mediumImpact();
          context.read<FeedbackFormBloc>().add(const FeedbackFormReset());
          context.go(RouteNames.thankYou);
        } else if (state.mediaPickError != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.mediaPickError!)));
        }
      },
      builder: (context, state) {
        final bloc = context.read<FeedbackFormBloc>();
        final isSubmitting =
            state.submissionStatus == FeedbackSubmissionStatus.submitting;
        final isFailed =
            state.submissionStatus == FeedbackSubmissionStatus.failure;

        return PopScope(
          canPop: !isSubmitting,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Attach Media'),
              bottom: const StepProgressBar(currentStep: 3, totalSteps: 3),
            ),
            body: ResponsiveBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                        'Add screenshots or video',
                        style: theme.textTheme.headlineSmall,
                      )
                      .animate()
                      .fadeIn(duration: 300.ms)
                      .slideY(begin: 0.08, end: 0),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                        '${state.mediaItems.length} of ${FeedbackFormState.maxMediaCount} selected (optional)',
                        style: theme.textTheme.bodyMedium,
                      )
                      .animate()
                      .fadeIn(delay: 60.ms, duration: 300.ms)
                      .slideY(begin: 0.08, end: 0),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                        child: Padding(
                          padding: AppSpacing.cardPadding,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (state.isPickingMedia) ...[
                                const LinearProgressIndicator(),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                              MediaPickerActions(
                                enabled: state.canAddMoreMedia &&
                                    !state.isPickingMedia &&
                                    !isSubmitting,
                                onPick: (kind) =>
                                    bloc.add(MediaPickRequested(kind)),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              MediaPreviewGrid(
                                items: state.mediaItems,
                                onRemove: (i) => bloc.add(MediaRemoved(i)),
                              ),
                              if (isFailed && state.submissionError != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                InlineErrorBanner(
                                  message: state.submissionError!,
                                  onRetry: () =>
                                      bloc.add(const FeedbackSubmitted()),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.lg),
                              AnimatedPrimaryButton(
                                label:
                                    isFailed ? 'Retry Submit' : 'Submit Feedback',
                                icon: isFailed
                                    ? Icons.refresh_rounded
                                    : Icons.check_rounded,
                                isLoading: isSubmitting,
                                onPressed: () =>
                                    bloc.add(const FeedbackSubmitted()),
                              ),
                            ],
                          ),
                        ),
                      )
                      .animate()
                      .fadeIn(delay: 120.ms, duration: 300.ms)
                      .slideY(begin: 0.08, end: 0),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
