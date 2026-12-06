import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class StepProgressBar extends StatelessWidget implements PreferredSizeWidget {
  const StepProgressBar({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });

  final int currentStep;
  final int totalSteps;

  static const _labels = <String>['Details', 'Issue', 'Media'];

  @override
  Size get preferredSize => const Size.fromHeight(52);

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: 'feedback_step_progress',
      flightShuttleBuilder: (_, _, _, _, toHeroContext) => Material(
        type: MaterialType.transparency,
        child: toHeroContext.widget,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: _StepBarContent(
          currentStep: currentStep,
          totalSteps: totalSteps,
          labels: _labels,
        ),
      ),
    );
  }
}

class _StepBarContent extends StatelessWidget {
  const _StepBarContent({
    required this.currentStep,
    required this.totalSteps,
    required this.labels,
  });

  final int currentStep;
  final int totalSteps;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final progress = (currentStep / totalSteps).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (var i = 0; i < totalSteps; i++)
                Expanded(
                  child: _StepDotLabel(
                    index: i + 1,
                    label: i < labels.length ? labels[i] : 'Step ${i + 1}',
                    isActive: i + 1 == currentStep,
                    isCompleted: i + 1 < currentStep,
                    animate: !disableAnim,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: disableAnim
                  ? Duration.zero
                  : const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 4,
                  backgroundColor: colors.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StepDotLabel extends StatelessWidget {
  const _StepDotLabel({
    required this.index,
    required this.label,
    required this.isActive,
    required this.isCompleted,
    required this.animate,
  });

  final int index;
  final String label;
  final bool isActive;
  final bool isCompleted;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final highlighted = isActive || isCompleted;
    final duration = animate
        ? const Duration(milliseconds: 220)
        : Duration.zero;

    return Row(
      mainAxisAlignment: index == 1
          ? MainAxisAlignment.start
          : index == 3
          ? MainAxisAlignment.end
          : MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: duration,
          width: isActive ? 18 : 16,
          height: isActive ? 18 : 16,
          decoration: BoxDecoration(
            color: highlighted
                ? colors.primary
                : colors.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: isCompleted
              ? Icon(Icons.check_rounded, size: 11, color: colors.onPrimary)
              : Text(
                  '$index',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: highlighted
                        ? colors.onPrimary
                        : colors.onSurfaceVariant,
                  ),
                ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 11,
              fontWeight: highlighted ? FontWeight.w600 : FontWeight.w500,
              color: highlighted ? colors.primary : colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
