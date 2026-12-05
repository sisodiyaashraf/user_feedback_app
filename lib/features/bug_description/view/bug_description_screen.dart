import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../core/widgets/step_progress_bar.dart';
import '../../feedback_form/bloc/feedback_form_bloc.dart';
import '../../feedback_form/bloc/feedback_form_state.dart';
import '../widgets/bug_description_form.dart';

class BugDescriptionScreen extends StatelessWidget {
  const BugDescriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Describe Issue'),
        bottom: const StepProgressBar(currentStep: 2, totalSteps: 3),
      ),
      body: BlocListener<FeedbackFormBloc, FeedbackFormState>(
        listenWhen: (prev, curr) =>
            curr.bugDescriptionValidTick > prev.bugDescriptionValidTick,
        listener: (context, state) {
          if (!context.mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) {
            return;
          }
          AppLogger.nav('-> ${RouteNames.media}');
          context.push(RouteNames.media);
        },
        child: ResponsiveBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                    'What went wrong?',
                    style: theme.textTheme.headlineSmall,
                  )
                  .animate()
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.08, end: 0),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                    'Provide a clear title and at least 10 characters explaining the issue.',
                    style: theme.textTheme.bodyMedium,
                  )
                  .animate()
                  .fadeIn(delay: 60.ms, duration: 300.ms)
                  .slideY(begin: 0.08, end: 0),
              const SizedBox(height: AppSpacing.lg),
              const Card(
                    child: Padding(
                      padding: AppSpacing.cardPadding,
                      child: BugDescriptionForm(),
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
  }
}
