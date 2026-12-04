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
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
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
                size: 38,
                color: colors.primary,
              ),
            )
            .animate()
            .fadeIn(duration: 420.ms, curve: Curves.easeOutCubic)
            .scale(begin: const Offset(0.85, 0.85), end: const Offset(1, 1)),
        const SizedBox(height: AppSpacing.lg),
        Text(
              'User Feedback',
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            )
            .animate()
            .fadeIn(delay: 100.ms, duration: 360.ms)
            .slideY(begin: 0.15, end: 0),
        const SizedBox(height: AppSpacing.xs),
        Text(
              'Sign in as the device owner to capture bug reports and media locally.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            )
            .animate()
            .fadeIn(delay: 180.ms, duration: 360.ms)
            .slideY(begin: 0.15, end: 0),
      ],
    );
  }
}
