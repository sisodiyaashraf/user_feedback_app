import 'package:flutter/material.dart';

class MediaCountRing extends StatelessWidget {
  const MediaCountRing({
    super.key,
    required this.count,
    required this.maxCount,
  });

  final int count;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final progress = (count / maxCount).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: disableAnim
                  ? Duration.zero
                  : const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              builder: (context, val, _) => CircularProgressIndicator(
                value: val,
                strokeWidth: 2.6,
                backgroundColor: colors.outline.withValues(alpha: 0.4),
                color: colors.primary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          AnimatedSwitcher(
            duration: disableAnim
                ? Duration.zero
                : const Duration(milliseconds: 180),
            child: Text(
              '$count/$maxCount',
              key: ValueKey(count),
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MediaSubmitProgress extends StatelessWidget {
  const MediaSubmitProgress({
    super.key,
    required this.label,
    this.progress,
  });

  final String label;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: progress, minHeight: 4),
        ),
      ],
    );
  }
}
