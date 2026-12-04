import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_names.dart';
import '../../../core/theme/app_spacing.dart';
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
        title: const Text('Collect Feedback'),
        actions: const [OwnerAppBarMenu()],
      ),
      body: BlocListener<FeedbackFormBloc, FeedbackFormState>(
        listenWhen: (prev, curr) =>
            prev.userDetailsValidTick != curr.userDetailsValidTick,
        listener: (context, state) {
          context.push(RouteNames.bugDescription);
        },
        child: ResponsiveBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const StepProgressBar(
                currentStep: 1,
                totalSteps: 3,
                stepLabel: 'User Details',
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Tell us who is reporting',
                style: theme.textTheme.headlineSmall,
              ).animate().fadeIn(duration: 300.ms),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Enter the user’s contact details so the team can follow up.',
                style: theme.textTheme.bodyMedium,
              ).animate().fadeIn(delay: 80.ms, duration: 300.ms),
              const SizedBox(height: AppSpacing.sm),
              BlocBuilder<FeedbackFormBloc, FeedbackFormState>(
                buildWhen: (prev, curr) => prev.deviceModel != curr.deviceModel,
                builder: (context, state) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: DeviceInfoChip(deviceModel: state.deviceModel),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              const Card(
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: UserDetailsForm(),
                ),
              ).animate().fadeIn(delay: 140.ms, duration: 340.ms).slideY(
                    begin: 0.06,
                    end: 0,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
