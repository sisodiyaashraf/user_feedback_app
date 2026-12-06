import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import 'google_button_content.dart';

class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({
    super.key,
    required this.isLoading,
    required this.onPressed,
    this.isSuccess = false,
    this.errorShakeCount = 0,
  });

  final bool isLoading;
  final bool isSuccess;
  final int errorShakeCount;
  final VoidCallback onPressed;

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  bool _pressed = false;

  bool get _interactive => !widget.isLoading && !widget.isSuccess;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void didUpdateWidget(covariant GoogleSignInButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.errorShakeCount > oldWidget.errorShakeCount &&
        !MediaQuery.disableAnimationsOf(context)) {
      _shakeController.forward(from: 0);
    }
    if (!_interactive && _pressed) {
      _pressed = false;
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!_interactive) return;
    HapticFeedback.lightImpact();
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final bgColor = isDark ? const Color(0xFF131314) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF444746)
        : const Color(0xFFDADCE0);
    final labelColor = isDark
        ? const Color(0xFFE3E3E3)
        : const Color(0xFF1F1F1F);
    final radius = BorderRadius.circular(AppSpacing.radiusButton);

    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final t = _shakeController.value;
        final offsetX = t == 0 || t == 1
            ? 0.0
            : math.sin(t * math.pi * 6) * (1.0 - t) * 8.0;
        return Transform.translate(offset: Offset(offsetX, 0), child: child);
      },
      child: Semantics(
        button: true,
        enabled: _interactive,
        liveRegion: widget.isLoading,
        label: widget.isLoading
            ? 'Continue with Google, signing in'
            : 'Continue with Google',
        child: ExcludeSemantics(
          child: AnimatedScale(
            scale: _pressed && _interactive ? 0.97 : 1.0,
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 110),
            curve: Curves.easeOutCubic,
            child: Material(
              color: bgColor,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(color: borderColor, width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _interactive ? _handleTap : null,
                onHighlightChanged: _interactive
                    ? (v) {
                        if (_pressed != v) setState(() => _pressed = v);
                      }
                    : null,
                borderRadius: radius,
                child: SizedBox(
                  width: double.infinity,
                  height: AppSpacing.buttonHeight,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      child: GoogleButtonInnerContent(
                        isSuccess: widget.isSuccess,
                        isLoading: widget.isLoading,
                        labelColor: labelColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
