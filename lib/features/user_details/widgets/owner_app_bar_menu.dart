import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_spacing.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_state.dart';
import 'owner_profile_sheet.dart';

class OwnerAppBarMenu extends StatelessWidget {
  const OwnerAppBarMenu({super.key});

  User? _resolveUser(BuildContext context) {
    try {
      final state = context.watch<AuthBloc>().state;
      if (state is Authenticated) return state.user;
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = _resolveUser(context);
    final label = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!.trim()
        : (user?.email ?? 'Owner');
    final initial = label.isNotEmpty ? label[0].toUpperCase() : 'O';
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: Semantics(
        button: true,
        label: 'Owner profile and menu',
        child: IconButton(
          tooltip: 'Account & Export',
          onPressed: () {
            HapticFeedback.selectionClick();
            showOwnerProfileSheet(context, user: user);
          },
          style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
          icon: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              shape: BoxShape.circle,
              border: Border.all(color: colors.primary.withValues(alpha: 0.3)),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: colors.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
