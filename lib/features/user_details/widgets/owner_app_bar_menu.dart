import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/route_names.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';

enum _OwnerMenuAction { exportData, signOut }

class OwnerAppBarMenu extends StatelessWidget {
  const OwnerAppBarMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_OwnerMenuAction>(
      tooltip: 'Owner options',
      onSelected: (action) {
        switch (action) {
          case _OwnerMenuAction.exportData:
            context.push(RouteNames.export);
          case _OwnerMenuAction.signOut:
            context.read<AuthBloc>().add(const SignOutRequested());
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: _OwnerMenuAction.exportData,
          child: Row(
            children: [
              Icon(Icons.download_rounded, size: 20),
              SizedBox(width: 12),
              Text('Export'),
            ],
          ),
        ),
        PopupMenuItem(
          value: _OwnerMenuAction.signOut,
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 20),
              SizedBox(width: 12),
              Text('Sign out'),
            ],
          ),
        ),
      ],
    );
  }
}
