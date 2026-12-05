import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import 'google_sign_in_button.dart';
import 'login_error_banner.dart';
import 'login_features_row.dart';

class LoginSheetContent extends StatelessWidget {
  const LoginSheetContent({
    super.key,
    required this.isLoading,
    required this.isSuccess,
    required this.errorMessage,
    required this.errorShakeCount,
    required this.animateEntry,
    required this.onDismissError,
    required this.onGoogleTap,
  });

  final bool isLoading;
  final bool isSuccess;
  final String? errorMessage;
  final int errorShakeCount;
  final bool animateEntry;
  final VoidCallback onDismissError;
  final VoidCallback onGoogleTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _staggered(
          delayMs: 160,
          child: Text(
            'Feedback Hub',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineLarge?.copyWith(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              height: 1.15,
              letterSpacing: -0.6,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        _staggered(
          delayMs: 220,
          child: Text(
            'Collect bug reports, beautifully.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const LoginFeaturesRow(baseDelayMs: 280),
        const SizedBox(height: AppSpacing.xl),
        _staggered(
          delayMs: 460,
          child: GoogleSignInButton(
            isLoading: isLoading,
            isSuccess: isSuccess,
            errorShakeCount: errorShakeCount,
            onPressed: onGoogleTap,
          ),
        ),
        LoginErrorBanner(message: errorMessage, onDismiss: onDismissError),
        const SizedBox(height: AppSpacing.lg),
        _staggered(delayMs: 520, child: const _LoginFooter()),
      ],
    );
  }

  Widget _staggered({required int delayMs, required Widget child}) {
    if (!animateEntry) return child;
    return child
        .animate()
        .fadeIn(delay: delayMs.ms, duration: 280.ms, curve: Curves.easeOutCubic)
        .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic);
  }
}

class _LoginFooter extends StatelessWidget {
  const _LoginFooter();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 14,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.xxs),
            Flexible(
              child: Text(
                'Only the device owner can collect feedback.',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Reports and media stay private on your device until exported.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
