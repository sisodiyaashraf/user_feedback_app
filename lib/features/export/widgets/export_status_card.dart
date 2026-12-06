import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../../core/theme/app_colors.dart';
import '../bloc/export_state.dart';
import 'export_result_views.dart';

class ExportStatusCard extends StatefulWidget {
  const ExportStatusCard({super.key, required this.state});

  final ExportState state;

  @override
  State<ExportStatusCard> createState() => _ExportStatusCardState();
}

class _ExportStatusCardState extends State<ExportStatusCard> {
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copyPath(String path) async {
    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: path));
    if (!mounted) return;
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: disableAnim ? Duration.zero : const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: KeyedSubtree(
        key: ValueKey(widget.state.runtimeType),
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return switch (widget.state) {
      ExportIdle(:final entryCount) => ExportStatusContent(
        icon: Icons.verified_user_outlined,
        secondaryIcon: Icons.lock_outline_rounded,
        accentColor: colors.primary,
        title: 'Protected CSV Export',
        subtitle: entryCount == null
            ? 'Verify with fingerprint, face, or device PIN to export.'
            : '$entryCount feedback ${entryCount == 1 ? 'entry' : 'entries'} ready for export.',
      ),
      ExportAuthenticating() => ExportStatusContent(
        icon: Icons.fingerprint_rounded,
        accentColor: colors.primary,
        title: 'Verifying identity...',
        subtitle: 'Confirm your fingerprint, face, or device PIN.',
        isLoading: true,
      ),
      ExportInProgress() => ExportStatusContent(
        icon: Icons.table_chart_outlined,
        accentColor: colors.primary,
        title: 'Creating CSV...',
        subtitle: 'Writing feedback report to Downloads/UserFeedback.',
        isLoading: true,
      ),
      ExportSuccess(:final path) => ExportSuccessContent(
        fileName: p.basename(path),
        copied: _copied,
        onCopy: () => _copyPath(path),
      ),
      ExportEmpty() => const ExportStatusContent(
        icon: Icons.inbox_outlined,
        secondaryIcon: Icons.edit_note_rounded,
        accentColor: AppColors.warning,
        title: 'Nothing to export yet',
        subtitle: 'Submit at least one feedback entry before exporting CSV.',
      ),
      ExportFailure(:final reason) => ExportFailureContent(reason: reason),
    };
  }
}
