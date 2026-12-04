import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_spacing.dart';
import '../bloc/user_details_bloc.dart';
import '../bloc/user_details_state.dart';

class UserDetailsScreen extends StatelessWidget {
  const UserDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('User Details')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: BlocBuilder<UserDetailsBloc, UserDetailsState>(
            builder: (context, state) {
              return Text(
                state.deviceModel.isEmpty
                    ? 'Step 1 of 3 — User Details'
                    : 'Device: ${state.deviceModel}',
                style: Theme.of(context).textTheme.bodyLarge,
              );
            },
          ),
        ),
      ),
    );
  }
}
