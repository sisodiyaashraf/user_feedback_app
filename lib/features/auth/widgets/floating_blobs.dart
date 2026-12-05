import 'dart:math' as math;

import 'package:flutter/material.dart';

class FloatingBlobs extends StatefulWidget {
  const FloatingBlobs({super.key, required this.isDark});

  final bool isDark;

  @override
  State<FloatingBlobs> createState() => _FloatingBlobsState();
}

class _FloatingBlobsState extends State<FloatingBlobs>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final tickerEnabled = TickerMode.of(context);
    if (disableAnimations || !tickerEnabled) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BlobsPainter(
          progress: _controller,
          isDark: widget.isDark,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BlobSpec {
  const _BlobSpec({
    required this.baseX,
    required this.baseY,
    required this.radiusFactor,
    required this.ampX,
    required this.ampY,
    required this.phase,
    required this.freqX,
    required this.freqY,
    required this.lightColor,
    required this.darkColor,
  });

  final double baseX;
  final double baseY;
  final double radiusFactor;
  final double ampX;
  final double ampY;
  final double phase;
  final double freqX;
  final double freqY;
  final Color lightColor;
  final Color darkColor;
}

class _BlobsPainter extends CustomPainter {
  _BlobsPainter({required this.progress, required this.isDark})
      : super(repaint: progress);

  final Animation<double> progress;
  final bool isDark;

  static const _blobs = <_BlobSpec>[
    _BlobSpec(
      baseX: 0.18,
      baseY: 0.24,
      radiusFactor: 0.34,
      ampX: 0.08,
      ampY: 0.10,
      phase: 0.0,
      freqX: 1,
      freqY: 2,
      lightColor: Color(0x40FFFFFF),
      darkColor: Color(0x388B8BFF),
    ),
    _BlobSpec(
      baseX: 0.84,
      baseY: 0.22,
      radiusFactor: 0.28,
      ampX: 0.09,
      ampY: 0.08,
      phase: 1.7,
      freqX: 2,
      freqY: 1,
      lightColor: Color(0x36C7D2FE),
      darkColor: Color(0x2E6366F1),
    ),
    _BlobSpec(
      baseX: 0.76,
      baseY: 0.78,
      radiusFactor: 0.32,
      ampX: 0.07,
      ampY: 0.09,
      phase: 3.1,
      freqX: 1,
      freqY: 1,
      lightColor: Color(0x33A5B4FC),
      darkColor: Color(0x2E38BDF8),
    ),
    _BlobSpec(
      baseX: 0.22,
      baseY: 0.76,
      radiusFactor: 0.22,
      ampX: 0.08,
      ampY: 0.07,
      phase: 4.5,
      freqX: 2,
      freqY: 1,
      lightColor: Color(0x2EFFFFFF),
      darkColor: Color(0x26A855F7),
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final theta = progress.value * 2 * math.pi;
    final baseDim = math.min(size.width, size.height);

    for (final blob in _blobs) {
      final dx = math.sin(theta * blob.freqX + blob.phase) * blob.ampX;
      final dy = math.cos(theta * blob.freqY + blob.phase) * blob.ampY;
      final center = Offset(
        size.width * (blob.baseX + dx),
        size.height * (blob.baseY + dy),
      );
      final radius = baseDim * blob.radiusFactor;
      final color = isDark ? blob.darkColor : blob.lightColor;

      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0.15, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius));

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BlobsPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
