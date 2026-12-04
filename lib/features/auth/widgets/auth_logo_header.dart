import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';

class AuthLogoHeader extends StatelessWidget {
  const AuthLogoHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                boxShadow: [
                  BoxShadow(
                    color: colors.primary.withValues(alpha: 0.14),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                Icons.bug_report_rounded,
                size: 36,
                color: colors.primary,
              ),
            )
            .animate()
            .fadeIn(duration: 300.ms, curve: Curves.easeOutCubic)
            .slideY(begin: 0.08, end: 0),
        const SizedBox(height: AppSpacing.lg),
        Text(
              'User Feedback',
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            )
            .animate()
            .fadeIn(delay: 60.ms, duration: 300.ms)
            .slideY(begin: 0.08, end: 0),
        const SizedBox(height: AppSpacing.xs),
        Text(
              'Sign in as the device owner to capture bug reports and media locally.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            )
            .animate()
            .fadeIn(delay: 120.ms, duration: 300.ms)
            .slideY(begin: 0.08, end: 0),
      ],
    );
  }
}
