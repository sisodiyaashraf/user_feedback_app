import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../bloc/export_bloc.dart';
import '../bloc/export_event.dart';
import 'export_sheet_content.dart';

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
        ? BlocProvider.value(
            value: existingBloc,
            child: const _ModalExportContainer(),
          )
        : BlocProvider(
            create: (_) => sl<ExportBloc>()..add(const ExportStarted()),
            child: const _ModalExportContainer(),
          ),
  );
}

class _ModalExportContainer extends StatelessWidget {
  const _ModalExportContainer();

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
