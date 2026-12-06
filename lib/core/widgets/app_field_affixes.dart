import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

class AppFieldPrefix extends StatelessWidget {
  const AppFieldPrefix({
    super.key,
    this.icon,
    this.chipText,
    required this.iconColor,
  });

  final IconData? icon;
  final String? chipText;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    if (icon == null && chipText == null) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Padding(
            padding: const EdgeInsets.only(left: 14, right: 6),
            child: Icon(icon, size: 20, color: iconColor),
          ),
        if (chipText != null)
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colors.outline.withValues(alpha: 0.5)),
            ),
            child: Text(
              chipText!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class AppFieldSuffix extends StatelessWidget {
  const AppFieldSuffix({
    super.key,
    required this.hasText,
    required this.isValid,
    required this.hasError,
    required this.onClear,
  });

  final bool hasText;
  final bool isValid;
  final bool hasError;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    if (!hasText && !isValid) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isValid && !hasError && hasText)
          const Padding(
            padding: EdgeInsets.only(right: 2),
            child: Icon(
              Icons.check_circle_rounded,
              size: 18,
              color: AppColors.success,
            ),
          ),
        if (hasText)
          IconButton(
            tooltip: 'Clear',
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              onClear();
            },
          ),
      ],
    );
  }
}
