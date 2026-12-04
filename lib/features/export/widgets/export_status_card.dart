import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../bloc/export_state.dart';

class ExportStatusCard extends StatelessWidget {
  const ExportStatusCard({super.key, required this.state});

  final ExportState state;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: KeyedSubtree(
            key: ValueKey(state.runtimeType),
            child: _buildBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return switch (state) {
      ExportIdle(:final entryCount) => _StatusContent(
        icon: Icons.verified_user_outlined,
        iconColor: Theme.of(context).colorScheme.primary,
        title: 'Protected CSV Export',
        subtitle: entryCount == null
            ? 'Authenticate with biometrics or device PIN to export.'
            : '$entryCount feedback ${entryCount == 1 ? 'entry' : 'entries'} ready on device.',
      ),
      ExportAuthenticating() => _StatusContent(
        icon: Icons.fingerprint_rounded,
        iconColor: Theme.of(context).colorScheme.primary,
        title: 'Authenticating...',
        subtitle: 'Confirm your fingerprint, face, or device PIN.',
        showProgress: true,
      ),
      ExportInProgress() => _StatusContent(
        icon: Icons.table_chart_outlined,
        iconColor: Theme.of(context).colorScheme.primary,
        title: 'Generating CSV...',
        subtitle: 'Saving feedback report into your Downloads folder.',
        showProgress: true,
      ),
      ExportSuccess(:final path) => _StatusContent(
        icon: Icons.check_circle_outline_rounded,
        iconColor: AppColors.success,
        title: 'Export Complete',
        subtitle: 'Saved ${p.basename(path)}\nLocation: $path',
      ),
      ExportEmpty() => _StatusContent(
        icon: Icons.inbox_outlined,
        iconColor: AppColors.warning,
        title: 'Nothing to export yet',
        subtitle: 'Submit at least one feedback entry before exporting CSV.',
      ),
      ExportFailure(:final reason) => _StatusContent(
        icon: Icons.error_outline_rounded,
        iconColor: AppColors.error,
        title: 'Export paused',
        subtitle: reason,
      ),
    };
  }
}

class _StatusContent extends StatelessWidget {
  const _StatusContent({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.showProgress = false,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: showProgress
              ? Padding(
                  padding: const EdgeInsets.all(18),
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: iconColor,
                  ),
                )
              : Icon(icon, size: 32, color: iconColor),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          style: theme.textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
