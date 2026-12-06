import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_names.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../export/bloc/export_bloc.dart';
import '../../export/widgets/export_bottom_sheet.dart';
import 'sign_out_confirm_card.dart';

Future<void> showOwnerProfileSheet(BuildContext parentContext, {User? user}) {
  return showModalBottomSheet<void>(
    context: parentContext,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        _OwnerProfileSheet(parentContext: parentContext, user: user),
  );
}

class _OwnerProfileSheet extends StatefulWidget {
  const _OwnerProfileSheet({required this.parentContext, required this.user});

  final BuildContext parentContext;
  final User? user;

  @override
  State<_OwnerProfileSheet> createState() => _OwnerProfileSheetState();
}

class _OwnerProfileSheetState extends State<_OwnerProfileSheet> {
  bool _confirmingSignOut = false;

  void _triggerExport() {
    Navigator.of(context).pop();
    if (!widget.parentContext.mounted) return;
    if (sl.isRegistered<ExportBloc>()) {
      showExportBottomSheet(widget.parentContext);
    } else {
      widget.parentContext.push(RouteNames.export);
    }
  }

  void _confirmSignOut() {
    Navigator.of(context).pop();
    if (!widget.parentContext.mounted) return;
    try {
      widget.parentContext.read<AuthBloc>().add(const SignOutRequested());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = widget.user?.displayName?.trim().isNotEmpty == true
        ? widget.user!.displayName!.trim()
        : 'Device Owner';
    final email = widget.user?.email ?? 'Signed-in owner';

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: theme.brightness == Brightness.dark
            ? const Border(top: BorderSide(color: AppColors.borderDark))
            : null,
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.outline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          OwnerProfileHeader(name: name, email: email),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.sm),
          AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 220),
            child: _confirmingSignOut
                ? SignOutConfirmCard(
                    onCancel: () => setState(() => _confirmingSignOut = false),
                    onConfirm: _confirmSignOut,
                  )
                : Column(
                    key: const ValueKey('menu'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusInput,
                          ),
                        ),
                        leading: Icon(
                          Icons.download_rounded,
                          color: colors.primary,
                        ),
                        title: const Text('Export data'),
                        subtitle: const Text('Save all owner feedback as CSV'),
                        onTap: _triggerExport,
                      ),
                      ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusInput,
                          ),
                        ),
                        leading: const Icon(
                          Icons.logout_rounded,
                          color: AppColors.error,
                        ),
                        title: const Text(
                          'Sign out',
                          style: TextStyle(color: AppColors.error),
                        ),
                        onTap: () => setState(() => _confirmingSignOut = true),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
