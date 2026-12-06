import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class StickyBottomBar extends StatelessWidget {
  const StickyBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final isCompactHeight = MediaQuery.sizeOf(context).height < 460;
    final bar = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bg.withValues(alpha: 0), bg.withValues(alpha: 0.94), bg],
          stops: const [0.0, 0.28, 0.52],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            isCompactHeight ? AppSpacing.sm : AppSpacing.lg,
            AppSpacing.md,
            isCompactHeight ? AppSpacing.xs : AppSpacing.md,
          ),
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.maxContentWidth,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );

    if (disableAnim) return bar;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: bar,
      ),
    );
  }
}
