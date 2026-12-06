import 'package:flutter/material.dart';

class DashedRectPainter extends CustomPainter {
  DashedRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(1);
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 12.0) {
        canvas.drawPath(metric.extractPath(d, d + 7.0), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedRectPainter old) => old.color != color;
}
