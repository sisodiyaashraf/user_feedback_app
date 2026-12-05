import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import 'login_hero.dart';
import 'login_sheet_content.dart';

class LoginLayout extends StatelessWidget {
  const LoginLayout({
    super.key,
    required this.isLoading,
    required this.isSuccess,
    required this.errorMessage,
    required this.errorShakeCount,
    required this.onDismissError,
    required this.onGoogleTap,
    this.onDebugLongPress,
  });

  final bool isLoading;
  final bool isSuccess;
  final String? errorMessage;
  final int errorShakeCount;
  final VoidCallback onDismissError;
  final VoidCallback onGoogleTap;
  final VoidCallback? onDebugLongPress;

  @override
  Widget build(BuildContext context) {
    final animateEntry = !MediaQuery.disableAnimationsOf(context);
    final sheet = LoginSheetContent(
      isLoading: isLoading,
      isSuccess: isSuccess,
      errorMessage: errorMessage,
      errorShakeCount: errorShakeCount,
      animateEntry: animateEntry,
      onDismissError: onDismissError,
      onGoogleTap: onGoogleTap,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 700) {
          return _WideLayout(
            hero: _buildHero(curvedBottom: false, animateEntry: animateEntry),
            sheet: sheet,
          );
        }
        return _PortraitLayout(
          constraints: constraints,
          hero: _buildHero(curvedBottom: true, animateEntry: animateEntry),
          sheet: sheet,
          animateEntry: animateEntry,
        );
      },
    );
  }

  Widget _buildHero({required bool curvedBottom, required bool animateEntry}) {
    final hero = LoginHero(
      curvedBottom: curvedBottom,
      onDebugLongPress: onDebugLongPress,
    );
    if (!animateEntry) return hero;
    return hero
        .animate()
        .fadeIn(duration: 320.ms, curve: Curves.easeOutCubic)
        .scale(
          begin: const Offset(1.03, 1.03),
          end: const Offset(1.0, 1.0),
          duration: 360.ms,
          curve: Curves.easeOutCubic,
        );
  }
}

class _PortraitLayout extends StatelessWidget {
  const _PortraitLayout({
    required this.constraints,
    required this.hero,
    required this.sheet,
    required this.animateEntry,
  });

  final BoxConstraints constraints;
  final Widget hero;
  final Widget sheet;
  final bool animateEntry;

  @override
  Widget build(BuildContext context) {
    final totalHeight = constraints.maxHeight;
    final heroHeight = totalHeight < 500
        ? (totalHeight * 0.36).clamp(140.0, 210.0)
        : (totalHeight * 0.45).clamp(210.0, 370.0);
    const overlap = 26.0;

    final card = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: sheet,
        ),
      ),
    );

    final animatedCard = animateEntry
        ? card
            .animate()
            .fadeIn(delay: 100.ms, duration: 300.ms, curve: Curves.easeOutCubic)
            .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic)
        : card;

    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: totalHeight),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: heroHeight + overlap,
              child: hero,
            ),
            Padding(
              padding: EdgeInsets.only(top: heroHeight),
              child: animatedCard,
            ),
          ],
        ),
      ),
    );
  }
}

class _WideLayout extends StatelessWidget {
  const _WideLayout({required this.hero, required this.sheet});

  final Widget hero;
  final Widget sheet;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(flex: 5, child: hero),
        Expanded(
          flex: 6,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: sheet,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
