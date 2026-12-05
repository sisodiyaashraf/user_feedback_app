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
import '../widgets/device_info_chip.dart';
import '../widgets/owner_app_bar_menu.dart';
import '../widgets/user_details_form.dart';

class UserDetailsScreen extends StatelessWidget {
  const UserDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Details'),
        actions: const [OwnerAppBarMenu()],
        bottom: const StepProgressBar(currentStep: 1, totalSteps: 3),
      ),
      body: BlocListener<FeedbackFormBloc, FeedbackFormState>(
        listenWhen: (prev, curr) =>
            curr.userDetailsValidTick > prev.userDetailsValidTick,
        listener: (context, state) {
          if (!context.mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) {
            return;
          }
          AppLogger.nav('-> ${RouteNames.bugDescription}');
          context.push(RouteNames.bugDescription);
        },
        child: ResponsiveBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                    'Tell us who is reporting',
                    style: theme.textTheme.headlineSmall,
                  )
                  .animate()
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.08, end: 0),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                    'Enter the user’s contact details so the team can follow up.',
                    style: theme.textTheme.bodyMedium,
                  )
                  .animate()
                  .fadeIn(delay: 60.ms, duration: 300.ms)
                  .slideY(begin: 0.08, end: 0),
              const SizedBox(height: AppSpacing.sm),
              BlocBuilder<FeedbackFormBloc, FeedbackFormState>(
                buildWhen: (prev, curr) =>
                    prev.deviceModel != curr.deviceModel ||
                    prev.entriesToday != curr.entriesToday,
                builder: (context, state) {
                  return Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      DeviceInfoChip(deviceModel: state.deviceModel),
                      DeviceInfoChip(
                        deviceModel: 'Entries today: ${state.entriesToday}',
                        icon: Icons.today_rounded,
                      ),
                    ],
                  );
                },
              ).animate().fadeIn(delay: 120.ms, duration: 300.ms),
              const SizedBox(height: AppSpacing.lg),
              const Card(
                    child: Padding(
                      padding: AppSpacing.cardPadding,
                      child: UserDetailsForm(),
                    ),
                  )
                  .animate()
                  .fadeIn(delay: 180.ms, duration: 300.ms)
                  .slideY(begin: 0.08, end: 0),
            ],
          ),
        ),
      ),
    );
  }
}
