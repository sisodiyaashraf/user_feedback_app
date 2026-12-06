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
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_state.dart';
import '../../feedback_form/bloc/feedback_form_bloc.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';
import '../../feedback_form/bloc/feedback_form_state.dart';
import '../widgets/entries_today_chip.dart';
import '../widgets/owner_app_bar_menu.dart';
import '../widgets/user_details_form.dart';

class UserDetailsScreen extends StatelessWidget {
  const UserDetailsScreen({super.key});

  String? _ownerFirstName(BuildContext context) {
    try {
      final authState = context.watch<AuthBloc>().state;
      if (authState is! Authenticated) return null;
      final name = authState.user.displayName?.trim();
      if (name != null && name.isNotEmpty) return name.split(' ').first;
      final email = authState.user.email?.trim();
      if (email != null && email.contains('@')) return email.split('@').first;
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final firstName = _ownerFirstName(context);
    final greeting = firstName != null
        ? 'Hi $firstName, who is reporting today?'
        : 'Tell us who is reporting';
    final initial = firstName != null && firstName.isNotEmpty
        ? firstName[0].toUpperCase()
        : 'U';
    final colors = Theme.of(context).colorScheme;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    final avatar = CircleAvatar(
      radius: 20,
      backgroundColor: colors.primaryContainer,
      child: Text(
        initial,
        style: TextStyle(fontWeight: FontWeight.w700, color: colors.primary),
      ),
    );

    const formCard = AppSurfaceCard(child: UserDetailsForm());

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('User Details'),
        actions: const [OwnerAppBarMenu()],
        bottom: const StepProgressBar(currentStep: 1, totalSteps: 3),
      ),
      body: BlocListener<FeedbackFormBloc, FeedbackFormState>(
        listenWhen: (prev, curr) =>
            curr.userDetailsValidTick > prev.userDetailsValidTick,
        listener: (context, state) {
          if (!context.mounted ||
              !(ModalRoute.of(context)?.isCurrent ?? true)) {
            return;
          }
          AppLogger.nav('-> ${RouteNames.bugDescription}');
          context.push(RouteNames.bugDescription);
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
                    AppScreenHeader(
                      leading: avatar,
                      title: greeting,
                      subtitle:
                          'Enter the reporter’s contact details so the team can follow up.',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    BlocBuilder<FeedbackFormBloc, FeedbackFormState>(
                      buildWhen: (prev, curr) =>
                          prev.entriesToday != curr.entriesToday,
                      builder: (context, state) {
                        return Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            EntriesTodayChip(count: state.entriesToday),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (disableAnim)
                      formCard
                    else
                      formCard
                          .animate()
                          .fadeIn(delay: 140.ms, duration: 280.ms)
                          .slideY(begin: 0.06, end: 0),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: StickyBottomBar(
                isKeyboardOpen: isKeyboardOpen,
                child: AnimatedPrimaryButton(
                  label: 'Continue',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () => context.read<FeedbackFormBloc>().add(
                    const UserDetailsSubmitted(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
