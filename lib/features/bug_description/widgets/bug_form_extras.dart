import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

class BugTipsHintCard extends StatelessWidget {
  const BugTipsHintCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
      ),
      child: Row(
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            size: 18,
            color: colors.primary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'Mention steps to reproduce, expected vs actual result',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DescriptionCounterRow extends StatelessWidget {
  const DescriptionCounterRow({
    super.key,
    required this.length,
    required this.softLimit,
  });

  final int length;
  final int softLimit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (length) {
      _ when length >= softLimit => AppColors.error,
      _ when length >= (softLimit * 0.8).round() => AppColors.warning,
      _ when length >= 10 => AppColors.success,
      _ => theme.colorScheme.onSurfaceVariant,
    };

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            length < 10 ? 'Min 10 characters' : 'Looks good',
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(color: color),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 140),
          child: Text(
            '$length / $softLimit',
            key: ValueKey(length),
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
