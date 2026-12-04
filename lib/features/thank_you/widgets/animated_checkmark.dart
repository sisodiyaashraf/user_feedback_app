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
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _CheckmarkPainter(
              progress: Curves.easeOutCubic.transform(_controller.value),
              color: AppColors.success,
              fillColor: AppColors.success.withValues(alpha: 0.12),
            ),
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
    final ringPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * ringProgress,
      false,
      ringPaint,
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
    canvas.drawPath(path, ringPaint);
  }

  @override
  bool shouldRepaint(_CheckmarkPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
