import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class AnimatedCheckmark extends StatefulWidget {
  const AnimatedCheckmark({super.key, this.size = 88});

  final double size;

  @override
  State<AnimatedCheckmark> createState() => _AnimatedCheckmarkState();
}

class _AnimatedCheckmarkState extends State<AnimatedCheckmark>
    with TickerProviderStateMixin {
  late final AnimationController _drawController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final tickerEnabled = TickerMode.of(context);
    if (disableAnim || !tickerEnabled) {
      _drawController.value = 1.0;
      _pulseController.stop();
      _pulseController.value = 0;
    } else {
      if (_drawController.status == AnimationStatus.dismissed) {
        _drawController.forward();
      }
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _drawController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size + 20,
      height: widget.size + 20,
      child: AnimatedBuilder(
        animation: Listenable.merge([_drawController, _pulseController]),
        builder: (context, _) {
          final pulse = _pulseController.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: 0.96 + pulse * 0.12,
                child: Container(
                  width: widget.size + 12,
                  height: widget.size + 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.success.withValues(
                        alpha: 0.25 * (1 - pulse * 0.5),
                      ),
                      width: 2,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: widget.size,
                height: widget.size,
                child: CustomPaint(
                  painter: _CheckmarkPainter(
                    progress: Curves.easeOutCubic.transform(
                      _drawController.value,
                    ),
                    color: AppColors.success,
                    fillColor: AppColors.success.withValues(alpha: 0.12),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CheckmarkPainter extends CustomPainter {
  const _CheckmarkPainter({
    required this.progress,
    required this.color,
    required this.fillColor,
  });

  final double progress;
  final Color color;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 4;
    canvas.drawCircle(center, radius, Paint()..color = fillColor);

    final ringProgress = (progress / 0.55).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * ringProgress,
      false,
      paint,
    );

    final checkProgress = ((progress - 0.45) / 0.55).clamp(0.0, 1.0);
    if (checkProgress <= 0) return;

    final start = Offset(size.width * 0.28, size.height * 0.52);
    final mid = Offset(size.width * 0.44, size.height * 0.67);
    final end = Offset(size.width * 0.72, size.height * 0.36);
    final path = Path()..moveTo(start.dx, start.dy);
    if (checkProgress < 0.45) {
      final t = checkProgress / 0.45;
      path.lineTo(
        start.dx + (mid.dx - start.dx) * t,
        start.dy + (mid.dy - start.dy) * t,
      );
    } else {
      final t = (checkProgress - 0.45) / 0.55;
      path
        ..lineTo(mid.dx, mid.dy)
        ..lineTo(
          mid.dx + (end.dx - mid.dx) * t,
          mid.dy + (end.dy - mid.dy) * t,
        );
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CheckmarkPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
