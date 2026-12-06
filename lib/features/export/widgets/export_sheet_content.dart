import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/animated_primary_button.dart';
import '../bloc/export_bloc.dart';
import '../bloc/export_event.dart';
import '../bloc/export_state.dart';
import 'export_status_card.dart';
import 'export_steps_list.dart';

Future<void> showExportBottomSheet(BuildContext context) {
  ExportBloc? existingBloc;
  try {
    existingBloc = context.read<ExportBloc>();
  } catch (_) {}

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => existingBloc != null
        ? BlocProvider.value(value: existingBloc, child: const _ModalContainer())
        : BlocProvider(
            create: (_) => sl<ExportBloc>()..add(const ExportStarted()),
            child: const _ModalContainer(),
          ),
  );
}

class _ModalContainer extends StatelessWidget {
  const _ModalContainer();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: theme.brightness == Brightness.dark
            ? const Border(top: BorderSide(color: AppColors.borderDark))
            : null,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        child: const ExportSheetContent(showDragHandle: true),
      ),
    );
  }
}

class ExportSheetContent extends StatefulWidget {
  const ExportSheetContent({super.key, this.showDragHandle = true});

  final bool showDragHandle;

  @override
  State<ExportSheetContent> createState() => _ExportSheetContentState();
}

class _ExportSheetContentState extends State<ExportSheetContent> {
  int? _knownEntryCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocConsumer<ExportBloc, ExportState>(
      listener: (context, state) {
        if (state is ExportIdle && state.entryCount != null) {
          _knownEntryCount = state.entryCount;
        } else if (state is ExportEmpty) {
          _knownEntryCount = 0;
        } else if (state is ExportSuccess) {
          HapticFeedback.mediumImpact();
        }
      },
      builder: (context, state) {
        if (state is ExportIdle && state.entryCount != null) {
          _knownEntryCount = state.entryCount;
        }
        final isBusy = state is ExportAuthenticating || state is ExportInProgress;
        final buttonLabel = switch (state) {
          ExportFailure() => 'Try Again',
          ExportSuccess() => 'Export Again',
          _ => 'Export to CSV',
        };
        final count = state is ExportEmpty ? 0 : _knownEntryCount;

        return PopScope(
          canPop: !isBusy,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.showDragHandle)
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    decoration: BoxDecoration(color: colors.outline, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
              _SheetHeader(count: count),
              const SizedBox(height: AppSpacing.md),
              ExportStepsList(state: state),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm + 2),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                ),
                child: ExportStatusCard(state: state),
              ),
              const SizedBox(height: AppSpacing.md),
              AnimatedPrimaryButton(
                label: buttonLabel,
                icon: state is ExportFailure ? Icons.refresh_rounded : Icons.download_rounded,
                isLoading: isBusy,
                onPressed: isBusy ? null : () => context.read<ExportBloc>().add(const ExportRequested()),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.count});

  final int? count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(12)),
          child: Icon(Icons.download_rounded, color: colors.primary),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Export Feedback', style: theme.textTheme.titleLarge),
              Text('Owner-verified CSV export', style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
            ],
          ),
        ),
        if (count != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: colors.surfaceContainerHighest, borderRadius: BorderRadius.circular(20)),
            child: Text('$count ${count == 1 ? 'entry' : 'entries'}', style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
      ],
    );
  }
}
