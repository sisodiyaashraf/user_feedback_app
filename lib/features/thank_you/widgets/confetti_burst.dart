import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key});

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  late final List<_Particle> _particles = _generateParticles();
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && !MediaQuery.disableAnimationsOf(context)) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static List<_Particle> _generateParticles() {
    final rng = math.Random(42);
    const palette = <Color>[
      AppColors.primaryLight,
      AppColors.success,
      AppColors.warning,
      Color(0xFF38BDF8),
      Color(0xFFF472B6),
    ];
    return List.generate(22, (i) {
      final angle = -math.pi * (0.15 + rng.nextDouble() * 0.7);
      final speed = 130.0 + rng.nextDouble() * 190.0;
      return _Particle(
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed - 40,
        size: 5.0 + rng.nextDouble() * 5.0,
        spin: (rng.nextDouble() - 0.5) * 8,
        color: palette[i % palette.length],
        isCircle: i.isEven,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ConfettiPainter(
            progress: _controller,
            particles: _particles,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.vx,
    required this.vy,
    required this.size,
    required this.spin,
    required this.color,
    required this.isCircle,
  });

  final double vx;
  final double vy;
  final double size;
  final double spin;
  final Color color;
  final bool isCircle;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress, required this.particles})
    : super(repaint: progress);

  final Animation<double> progress;
  final List<_Particle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1 || size.isEmpty) return;

    final origin = Offset(size.width / 2, size.height * 0.34);
    final opacity = (1.0 - Curves.easeIn.transform(t)).clamp(0.0, 1.0);
    const gravity = 380.0;

    for (final p in particles) {
      final dt = t * 1.5;
      final x = origin.dx + p.vx * dt;
      final y = origin.dy + p.vy * dt + 0.5 * gravity * dt * dt;
      final paint = Paint()..color = p.color.withValues(alpha: opacity * 0.9);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * dt);
      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.6,
            ),
            const Radius.circular(1.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => false;
}
