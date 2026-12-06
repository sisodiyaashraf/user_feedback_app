import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';
import 'media_source_sheet.dart';

class DashedUploadCard extends StatefulWidget {
  const DashedUploadCard({
    super.key,
    required this.enabled,
    required this.atMaxLimit,
    required this.isBusy,
    required this.onPick,
  });

  final bool enabled;
  final bool atMaxLimit;
  final bool isBusy;
  final void Function(MediaPickKind kind) onPick;

  @override
  State<DashedUploadCard> createState() => _DashedUploadCardState();
}

class _DashedUploadCardState extends State<DashedUploadCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final Animation<double> _pulseScale = Tween<double>(begin: 1.0, end: 1.08)
      .animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant DashedUploadCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final active = widget.enabled && !MediaQuery.disableAnimationsOf(context) && TickerMode.of(context);
    if (!active) {
      _pulseController.stop();
      _pulseController.value = 0;
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final active = widget.enabled;
    final borderColor = active ? colors.primary.withValues(alpha: 0.5) : colors.outline.withValues(alpha: 0.5);

    return Opacity(
      opacity: widget.atMaxLimit ? 0.65 : 1.0,
      child: Material(
        color: active ? colors.primaryContainer.withValues(alpha: 0.35) : colors.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: active
              ? () {
                  HapticFeedback.lightImpact();
                  showMediaSourceSheet(context, onSelected: widget.onPick);
                }
              : null,
          child: CustomPaint(
            painter: _DashedRectPainter(color: borderColor, radius: AppSpacing.radiusInput),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: _pulseScale,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: active ? colors.primary.withValues(alpha: 0.14) : colors.surfaceContainerHighest,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        widget.atMaxLimit ? Icons.check_circle_outline_rounded : Icons.add_photo_alternate_outlined,
                        size: 26,
                        color: active ? colors.primary : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    widget.atMaxLimit
                        ? 'Maximum 5 files attached'
                        : (widget.isBusy ? 'Opening media picker...' : 'Tap to attach photo or video'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    widget.atMaxLimit ? 'Remove a file below to replace it' : 'Camera, gallery screenshots, or screen recordings',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  _DashedRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(1);
    final path = Path()..addRRect(rrect);
    final paint = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1.5;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 12.0) {
        canvas.drawPath(metric.extractPath(d, d + 7.0), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRectPainter old) => old.color != color;
}
