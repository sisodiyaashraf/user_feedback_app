import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'floating_blobs.dart';

class LoginHero extends StatelessWidget {
  const LoginHero({
    super.key,
    this.onDebugLongPress,
    this.curvedBottom = true,
  });

  final VoidCallback? onDebugLongPress;
  final bool curvedBottom;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradientColors = isDark
        ? const [Color(0xFF16182C), Color(0xFF23264A), Color(0xFF31356B)]
        : const [Color(0xFF4747C2), AppColors.primaryLight, Color(0xFF7D7CEB)];

    final heroBody = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FloatingBlobs(isDark: isDark),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.only(bottom: curvedBottom ? 24 : 0),
              child: Center(
                child: _BreathingGlassCard(
                  isDark: isDark,
                  onLongPress: kDebugMode ? onDebugLongPress : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return RepaintBoundary(
      child: curvedBottom
          ? ClipPath(clipper: _HeroBottomCurveClipper(), child: heroBody)
          : heroBody,
    );
  }
}

class _HeroBottomCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const curveDepth = 24.0;
    return Path()
      ..lineTo(0, size.height - curveDepth)
      ..quadraticBezierTo(
        size.width / 2,
        size.height + curveDepth,
        size.width,
        size.height - curveDepth,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _BreathingGlassCard extends StatefulWidget {
  const _BreathingGlassCard({required this.isDark, this.onLongPress});

  final bool isDark;
  final VoidCallback? onLongPress;

  @override
  State<_BreathingGlassCard> createState() => _BreathingGlassCardState();
}

class _BreathingGlassCardState extends State<_BreathingGlassCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    _scale = Tween<double>(begin: 1.0, end: 1.045).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final tickerEnabled = TickerMode.of(context);
    if (disableAnimations || !tickerEnabled) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fill = Colors.white.withValues(alpha: widget.isDark ? 0.10 : 0.18);
    final border = Colors.white.withValues(alpha: widget.isDark ? 0.22 : 0.38);
    final glow = widget.isDark
        ? AppColors.primaryDark.withValues(alpha: 0.34)
        : Colors.white.withValues(alpha: 0.28);

    final card = ScaleTransition(
      scale: _scale,
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: border, width: 1.2),
          boxShadow: [
            BoxShadow(color: glow, blurRadius: 32, spreadRadius: 2),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: const Icon(
          Icons.bug_report_rounded,
          size: 42,
          color: Colors.white,
        ),
      ),
    );

    if (widget.onLongPress == null) return card;

    return GestureDetector(
      onLongPress: widget.onLongPress,
      behavior: HitTestBehavior.opaque,
      child: card,
    );
  }
}
