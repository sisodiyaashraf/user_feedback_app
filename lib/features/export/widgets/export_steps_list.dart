import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../bloc/export_state.dart';

enum _StepStatus { pending, active, done, error }

class ExportStepsList extends StatelessWidget {
  const ExportStepsList({super.key, required this.state});

  final ExportState state;

  @override
  Widget build(BuildContext context) {
    final steps = _resolveSteps(state);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          _StepRow(
            icon: steps[i].icon,
            title: steps[i].title,
            status: steps[i].status,
          ),
          if (i < steps.length - 1)
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(left: 13),
                width: 2,
                height: 10,
                color: steps[i].status == _StepStatus.done
                    ? AppColors.success.withValues(alpha: 0.5)
                    : Theme.of(context).colorScheme.outline.withValues(alpha: 0.4),
              ),
            ),
        ],
      ],
    );
  }

  List<({IconData icon, String title, _StepStatus status})> _resolveSteps(
    ExportState state,
  ) {
    return switch (state) {
      ExportIdle() || ExportEmpty() => const [
        (icon: Icons.fingerprint_rounded, title: 'Verify identity', status: _StepStatus.pending),
        (icon: Icons.table_chart_outlined, title: 'Create CSV', status: _StepStatus.pending),
        (icon: Icons.download_done_rounded, title: 'Saved', status: _StepStatus.pending),
      ],
      ExportAuthenticating() => const [
        (icon: Icons.fingerprint_rounded, title: 'Verify identity', status: _StepStatus.active),
        (icon: Icons.table_chart_outlined, title: 'Create CSV', status: _StepStatus.pending),
        (icon: Icons.download_done_rounded, title: 'Saved', status: _StepStatus.pending),
      ],
      ExportInProgress() => const [
        (icon: Icons.fingerprint_rounded, title: 'Verify identity', status: _StepStatus.done),
        (icon: Icons.table_chart_outlined, title: 'Create CSV', status: _StepStatus.active),
        (icon: Icons.download_done_rounded, title: 'Saved', status: _StepStatus.pending),
      ],
      ExportSuccess() => const [
        (icon: Icons.fingerprint_rounded, title: 'Verify identity', status: _StepStatus.done),
        (icon: Icons.table_chart_outlined, title: 'Create CSV', status: _StepStatus.done),
        (icon: Icons.download_done_rounded, title: 'Saved', status: _StepStatus.done),
      ],
      ExportFailure(:final reason) => _failureSteps(reason),
    };
  }

  List<({IconData icon, String title, _StepStatus status})> _failureSteps(
    String reason,
  ) {
    final isCsvFailure =
        reason.contains('CSV') || reason.contains('Downloads');
    return [
      (
        icon: Icons.fingerprint_rounded,
        title: 'Verify identity',
        status: isCsvFailure ? _StepStatus.done : _StepStatus.error,
      ),
      (
        icon: Icons.table_chart_outlined,
        title: 'Create CSV',
        status: isCsvFailure ? _StepStatus.error : _StepStatus.pending,
      ),
      const (
        icon: Icons.download_done_rounded,
        title: 'Saved',
        status: _StepStatus.pending,
      ),
    ];
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.icon,
    required this.title,
    required this.status,
  });

  final IconData icon;
  final String title;
  final _StepStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    final accent = switch (status) {
      _StepStatus.pending => colors.onSurfaceVariant,
      _StepStatus.active => colors.primary,
      _StepStatus.done => AppColors.success,
      _StepStatus.error => AppColors.error,
    };
    final bg = status == _StepStatus.pending
        ? colors.surfaceContainerHighest
        : accent.withValues(alpha: 0.14);

    return Row(
      children: [
        AnimatedContainer(
          duration: disableAnim ? Duration.zero : const Duration(milliseconds: 220),
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: switch (status) {
            _StepStatus.active => Padding(
              padding: const EdgeInsets.all(6),
              child: CircularProgressIndicator(strokeWidth: 2, color: accent),
            ),
            _StepStatus.done => Icon(Icons.check_rounded, size: 16, color: accent),
            _StepStatus.error => Icon(Icons.close_rounded, size: 16, color: accent),
            _StepStatus.pending => Icon(icon, size: 15, color: accent),
          },
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: status == _StepStatus.pending
                  ? FontWeight.w500
                  : FontWeight.w600,
              color: status == _StepStatus.pending
                  ? colors.onSurfaceVariant
                  : colors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
