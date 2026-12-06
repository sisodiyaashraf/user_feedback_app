import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class AppStatusIllustration extends StatelessWidget {
  const AppStatusIllustration({
    super.key,
    required this.icon,
    required this.accentColor,
    this.secondaryIcon,
    this.size = 72,
    this.isLoading = false,
  });

  final IconData icon;
  final IconData? secondaryIcon;
  final Color accentColor;
  final double size;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 16,
      height: size + 8,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: accentColor.withValues(alpha: 0.22),
                width: 1.5,
              ),
            ),
            child: isLoading
                ? Padding(
                    padding: EdgeInsets.all(size * 0.28),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: accentColor,
                    ),
                  )
                : Icon(icon, size: size * 0.44, color: accentColor),
          ),
          if (secondaryIcon != null && !isLoading)
            Positioned(
              right: 4,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.xxs + 1),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(secondaryIcon, size: 14, color: accentColor),
              ),
            ),
        ],
      ),
    );
  }
}
