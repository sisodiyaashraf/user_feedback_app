import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';

class DeviceInfoChip extends StatelessWidget {
  const DeviceInfoChip({
    super.key,
    required this.deviceModel,
    this.icon = Icons.smartphone_rounded,
  });

  final String deviceModel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    if (deviceModel.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colors.primary),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              deviceModel,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
