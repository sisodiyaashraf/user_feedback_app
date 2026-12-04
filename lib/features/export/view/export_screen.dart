import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/animated_primary_button.dart';
import '../../../core/widgets/responsive_body.dart';
import '../bloc/export_bloc.dart';
import '../bloc/export_event.dart';
import '../bloc/export_state.dart';
import '../widgets/export_status_card.dart';

class ExportScreen extends StatelessWidget {
  const ExportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<ExportBloc, ExportState>(
      listener: (context, state) {
        if (state is ExportSuccess) {
          HapticFeedback.mediumImpact();
        }
      },
      builder: (context, state) {
        final isBusy =
            state is ExportAuthenticating || state is ExportInProgress;
        final buttonLabel = switch (state) {
          ExportFailure() => 'Try Again',
          ExportSuccess() => 'Export Again',
          _ => 'Export to CSV',
        };

        return PopScope(
          canPop: !isBusy,
          child: Scaffold(
            appBar: AppBar(title: const Text('Export Feedback')),
            body: ResponsiveBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                        'Download feedback report',
                        style: theme.textTheme.headlineSmall,
                      )
                      .animate()
                      .fadeIn(duration: 300.ms)
                      .slideY(begin: 0.08, end: 0),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                        'Requires device owner fingerprint, face, or PIN verification.',
                        style: theme.textTheme.bodyMedium,
                      )
                      .animate()
                      .fadeIn(delay: 60.ms, duration: 300.ms)
                      .slideY(begin: 0.08, end: 0),
                  const SizedBox(height: AppSpacing.lg),
                  ExportStatusCard(state: state)
                      .animate()
                      .fadeIn(delay: 120.ms, duration: 300.ms)
                      .slideY(begin: 0.08, end: 0),
                  const SizedBox(height: AppSpacing.lg),
                  AnimatedPrimaryButton(
                        label: buttonLabel,
                        icon: Icons.download_rounded,
                        isLoading: isBusy,
                        onPressed: isBusy
                            ? null
                            : () => context
                                .read<ExportBloc>()
                                .add(const ExportRequested()),
                      )
                      .animate()
                      .fadeIn(delay: 180.ms, duration: 300.ms)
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
