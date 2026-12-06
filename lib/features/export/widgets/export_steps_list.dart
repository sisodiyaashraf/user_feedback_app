import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../bloc/export_state.dart';
import 'export_step_row.dart';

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
          ExportStepRow(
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
                color: steps[i].status == ExportStepStatus.done
                    ? AppColors.success.withValues(alpha: 0.5)
                    : Theme.of(
                        context,
                      ).colorScheme.outline.withValues(alpha: 0.4),
              ),
            ),
        ],
      ],
    );
  }

  List<({IconData icon, String title, ExportStepStatus status})> _resolveSteps(
    ExportState state,
  ) {
    return switch (state) {
      ExportIdle() || ExportEmpty() => const [
        (
          icon: Icons.fingerprint_rounded,
          title: 'Verify identity',
          status: ExportStepStatus.pending,
        ),
        (
          icon: Icons.table_chart_outlined,
          title: 'Create CSV',
          status: ExportStepStatus.pending,
        ),
        (
          icon: Icons.download_done_rounded,
          title: 'Saved',
          status: ExportStepStatus.pending,
        ),
      ],
      ExportAuthenticating() => const [
        (
          icon: Icons.fingerprint_rounded,
          title: 'Verify identity',
          status: ExportStepStatus.active,
        ),
        (
          icon: Icons.table_chart_outlined,
          title: 'Create CSV',
          status: ExportStepStatus.pending,
        ),
        (
          icon: Icons.download_done_rounded,
          title: 'Saved',
          status: ExportStepStatus.pending,
        ),
      ],
      ExportInProgress() => const [
        (
          icon: Icons.fingerprint_rounded,
          title: 'Verify identity',
          status: ExportStepStatus.done,
        ),
        (
          icon: Icons.table_chart_outlined,
          title: 'Create CSV',
          status: ExportStepStatus.active,
        ),
        (
          icon: Icons.download_done_rounded,
          title: 'Saved',
          status: ExportStepStatus.pending,
        ),
      ],
      ExportSuccess() => const [
        (
          icon: Icons.fingerprint_rounded,
          title: 'Verify identity',
          status: ExportStepStatus.done,
        ),
        (
          icon: Icons.table_chart_outlined,
          title: 'Create CSV',
          status: ExportStepStatus.done,
        ),
        (
          icon: Icons.download_done_rounded,
          title: 'Saved',
          status: ExportStepStatus.done,
        ),
      ],
      ExportFailure(:final reason) => _failureSteps(reason),
    };
  }

  List<({IconData icon, String title, ExportStepStatus status})> _failureSteps(
    String reason,
  ) {
    final isCsvFailure = reason.contains('CSV') || reason.contains('Downloads');
    return [
      (
        icon: Icons.fingerprint_rounded,
        title: 'Verify identity',
        status: isCsvFailure ? ExportStepStatus.done : ExportStepStatus.error,
      ),
      (
        icon: Icons.table_chart_outlined,
        title: 'Create CSV',
        status: isCsvFailure
            ? ExportStepStatus.error
            : ExportStepStatus.pending,
      ),
      const (
        icon: Icons.download_done_rounded,
        title: 'Saved',
        status: ExportStepStatus.pending,
      ),
    ];
  }
}
