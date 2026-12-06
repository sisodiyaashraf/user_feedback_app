import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/animated_primary_button.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/inline_error_banner.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../core/widgets/step_progress_bar.dart';
import '../../../core/widgets/sticky_bottom_bar.dart';
import '../../feedback_form/bloc/feedback_form_bloc.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';
import '../../feedback_form/bloc/feedback_form_state.dart';
import '../widgets/media_count_ring.dart';
import '../widgets/media_picker_actions.dart';
import '../widgets/media_preview_grid.dart';

class MediaCollectionScreen extends StatelessWidget {
  const MediaCollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return BlocConsumer<FeedbackFormBloc, FeedbackFormState>(
      listenWhen: (prev, curr) =>
          (prev.submissionStatus != curr.submissionStatus &&
              (curr.submissionStatus is SubmissionSuccess ||
                  curr.submissionStatus is SubmissionFailure)) ||
          (prev.mediaPickError != curr.mediaPickError &&
              curr.mediaPickError != null),
      listener: (context, state) {
        if (!context.mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) {
          return;
        }
        final status = state.submissionStatus;
        if (status is SubmissionSuccess) {
          HapticFeedback.mediumImpact();
          AppLogger.nav('-> ${RouteNames.thankYou} id=${status.submissionId}');
          context.go(RouteNames.thankYou, extra: status.summary);
        } else if (state.mediaPickError != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.mediaPickError!)));
        }
      },
      builder: (context, state) {
        final bloc = context.read<FeedbackFormBloc>();
        final status = state.submissionStatus;
        final isSubmitting = status is SubmissionInProgress;
        final progressLabel = status is SubmissionInProgress
            ? status.progressLabel
            : null;
        final progressValue = status is SubmissionInProgress
            ? status.progressValue
            : null;
        final failureMsg = status is SubmissionFailure
            ? status.failure.message
            : null;

        final card = AppSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DashedUploadCard(
                enabled:
                    state.canAddMoreMedia &&
                    !state.isPickingMedia &&
                    !isSubmitting,
                atMaxLimit: !state.canAddMoreMedia,
                isBusy: state.isPickingMedia,
                onPick: (kind) => bloc.add(MediaPickRequested(kind)),
              ),
              const SizedBox(height: AppSpacing.md),
              MediaPreviewGrid(
                items: state.mediaItems,
                enabled: !isSubmitting,
                onRemove: (i) => bloc.add(MediaRemoved(i)),
              ),
              if (failureMsg != null) ...[
                const SizedBox(height: AppSpacing.md),
                InlineErrorBanner(
                  message: failureMsg,
                  onRetry: isSubmitting
                      ? null
                      : () => bloc.add(const FeedbackSubmitted()),
                ),
              ],
            ],
          ),
        );

        return PopScope(
          canPop: !isSubmitting,
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            appBar: AppBar(
              leading: !isSubmitting && Navigator.of(context).canPop()
                  ? const AppBackButton()
                  : null,
              title: const Text('Attach Media'),
              bottom: const StepProgressBar(currentStep: 3, totalSteps: 3),
            ),
            body: Stack(
              children: [
                Positioned.fill(
                  child: AbsorbPointer(
                    absorbing: isSubmitting,
                    child: ResponsiveBody(
                      bottomPadding: 108,
                      isKeyboardOpen: isKeyboardOpen,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppScreenHeader(
                            title: 'Add screenshots or video',
                            subtitle:
                                'Saved privately to your Downloads/UserFeedback folder.',
                            trailing: MediaCountRing(
                              count: state.mediaItems.length,
                              maxCount: FeedbackFormState.maxMediaCount,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (disableAnim)
                            card
                          else
                            card
                                .animate()
                                .fadeIn(delay: 120.ms, duration: 280.ms)
                                .slideY(begin: 0.06, end: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: StickyBottomBar(
                    isKeyboardOpen: isKeyboardOpen,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isSubmitting && progressLabel != null) ...[
                          MediaSubmitProgress(
                            label: progressLabel,
                            progress: progressValue,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        AnimatedPrimaryButton(
                          label: failureMsg != null ? 'Retry Submit' : 'Submit Feedback',
                          icon: failureMsg != null ? Icons.refresh_rounded : Icons.check_rounded,
                          isLoading: isSubmitting,
                          onPressed: isSubmitting ? null : () => bloc.add(const FeedbackSubmitted()),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
