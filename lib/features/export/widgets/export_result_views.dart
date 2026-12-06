import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_status_illustration.dart';

class ExportStatusContent extends StatelessWidget {
  const ExportStatusContent({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    this.secondaryIcon,
    this.isLoading = false,
  });

  final IconData icon;
  final IconData? secondaryIcon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppStatusIllustration(
          icon: icon,
          secondaryIcon: secondaryIcon,
          accentColor: accentColor,
          isLoading: isLoading,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          style: theme.textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class ExportSuccessContent extends StatelessWidget {
  const ExportSuccessContent({
    super.key,
    required this.fileName,
    required this.copied,
    required this.onCopy,
  });

  final String fileName;
  final bool copied;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppStatusIllustration(
          icon: Icons.check_rounded,
          secondaryIcon: Icons.folder_outlined,
          accentColor: AppColors.success,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          fileName,
          style: theme.textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Saved to Downloads/UserFeedback',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.success,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: onCopy,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(140, 44),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          ),
          icon: Icon(
            copied ? Icons.check_rounded : Icons.copy_rounded,
            size: 17,
          ),
          label: Text(copied ? 'Path copied' : 'Copy path'),
        ),
      ],
    );
  }
}

class ExportFailureContent extends StatelessWidget {
  const ExportFailureContent({super.key, required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    final lower = reason.toLowerCase();
    final (IconData icon, String title) = switch (lower) {
      _ when lower.contains('cancel') => (
        Icons.do_not_disturb_on_outlined,
        'Verification canceled',
      ),
      _
          when lower.contains('enroll') ||
              lower.contains('pin') ||
              lower.contains('set up') =>
        (Icons.lock_open_rounded, 'Screen lock required'),
      _ when lower.contains('support') || lower.contains('available') => (
        Icons.phonelink_erase_outlined,
        'Authentication unavailable',
      ),
      _ when lower.contains('lock') || lower.contains('attempt') => (
        Icons.timer_outlined,
        'Temporarily locked out',
      ),
      _ => (Icons.error_outline_rounded, 'Export paused'),
    };
    return ExportStatusContent(
      icon: icon,
      secondaryIcon: Icons.refresh_rounded,
      accentColor: AppColors.error,
      title: title,
      subtitle: reason,
    );
  }
}
