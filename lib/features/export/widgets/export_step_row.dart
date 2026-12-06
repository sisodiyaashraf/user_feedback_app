import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

enum ExportStepStatus { pending, active, done, error }

class ExportStepRow extends StatelessWidget {
  const ExportStepRow({
    super.key,
    required this.icon,
    required this.title,
    required this.status,
  });

  final IconData icon;
  final String title;
  final ExportStepStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    final accent = switch (status) {
      ExportStepStatus.pending => colors.onSurfaceVariant,
      ExportStepStatus.active => colors.primary,
      ExportStepStatus.done => AppColors.success,
      ExportStepStatus.error => AppColors.error,
    };
    final bg = status == ExportStepStatus.pending
        ? colors.surfaceContainerHighest
        : accent.withValues(alpha: 0.14);

    return Row(
      children: [
        AnimatedContainer(
          duration: disableAnim
              ? Duration.zero
              : const Duration(milliseconds: 220),
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: switch (status) {
            ExportStepStatus.active => Padding(
              padding: const EdgeInsets.all(6),
              child: CircularProgressIndicator(strokeWidth: 2, color: accent),
            ),
            ExportStepStatus.done => Icon(
              Icons.check_rounded,
              size: 16,
              color: accent,
            ),
            ExportStepStatus.error => Icon(
              Icons.close_rounded,
              size: 16,
              color: accent,
            ),
            ExportStepStatus.pending => Icon(icon, size: 15, color: accent),
          },
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: status == ExportStepStatus.pending
                  ? FontWeight.w500
                  : FontWeight.w600,
              color: status == ExportStepStatus.pending
                  ? colors.onSurfaceVariant
                  : colors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
