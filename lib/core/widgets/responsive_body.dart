import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({
    super.key,
    required this.child,
    this.centerVertically = false,
    this.bottomPadding = AppSpacing.md,
    this.isKeyboardOpen = false,
  });

  final Widget child;
  final bool centerVertically;
  final double bottomPadding;
  final bool isKeyboardOpen;

  @override
  Widget build(BuildContext context) {
    final unconsumedInset = MediaQuery.viewInsetsOf(context).bottom;
    final resolvedBottom =
        (isKeyboardOpen ? AppSpacing.lg : bottomPadding) + unconsumedInset;

    return SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: AppSpacing.screenPadding.copyWith(bottom: resolvedBottom),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - AppSpacing.xl).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Align(
                  alignment: centerVertically
                      ? Alignment.center
                      : Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSpacing.maxContentWidth,
                    ),
                    child: child,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
