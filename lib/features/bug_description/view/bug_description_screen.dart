import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/animated_primary_button.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../core/widgets/step_progress_bar.dart';
import '../../../core/widgets/sticky_bottom_bar.dart';
import '../../feedback_form/bloc/feedback_form_bloc.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';
import '../../feedback_form/bloc/feedback_form_state.dart';
import '../widgets/bug_description_form.dart';

class BugDescriptionScreen extends StatelessWidget {
  const BugDescriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    const formCard = AppSurfaceCard(child: BugDescriptionForm());

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        leading: Navigator.of(context).canPop() ? const AppBackButton() : null,
        title: const Text('Describe Issue'),
        bottom: const StepProgressBar(currentStep: 2, totalSteps: 3),
      ),
      body: BlocListener<FeedbackFormBloc, FeedbackFormState>(
        listenWhen: (prev, curr) =>
            curr.bugDescriptionValidTick > prev.bugDescriptionValidTick,
        listener: (context, state) {
          if (!context.mounted ||
              !(ModalRoute.of(context)?.isCurrent ?? true)) {
            return;
          }
          AppLogger.nav('-> ${RouteNames.media}');
          context.push(RouteNames.media);
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: ResponsiveBody(
                bottomPadding: 108,
                isKeyboardOpen: isKeyboardOpen,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppScreenHeader(
                      title: 'What went wrong?',
                      subtitle:
                          'Choose a category and explain the issue clearly.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (disableAnim)
                      formCard
                    else
                      formCard
                          .animate()
                          .fadeIn(delay: 120.ms, duration: 280.ms)
                          .slideY(begin: 0.06, end: 0),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: BlocBuilder<FeedbackFormBloc, FeedbackFormState>(
                buildWhen: (prev, curr) => prev.category != curr.category,
                builder: (context, state) {
                  return StickyBottomBar(
                    isKeyboardOpen: isKeyboardOpen,
                    child: AnimatedPrimaryButton(
                      label: 'Continue to Media',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: state.category == null
                          ? null
                          : () => context.read<FeedbackFormBloc>().add(
                              const BugDescriptionSubmitted(),
                            ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
