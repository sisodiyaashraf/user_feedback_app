import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import 'google_logo.dart';

class GoogleButtonInnerContent extends StatelessWidget {
  const GoogleButtonInnerContent({
    super.key,
    required this.isSuccess,
    required this.isLoading,
    required this.labelColor,
  });

  final bool isSuccess;
  final bool isLoading;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (isSuccess) {
      return const Icon(
        Icons.check_rounded,
        key: ValueKey('ok'),
        size: 24,
        color: AppColors.success,
      );
    }
    if (isLoading) {
      return SizedBox(
        key: const ValueKey('loading'),
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.3,
          color: theme.colorScheme.primary,
        ),
      );
    }
    return Row(
      key: const ValueKey('google'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const GoogleLogo(size: 20),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            'Continue with Google',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              color: labelColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
