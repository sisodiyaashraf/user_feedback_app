import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_spacing.dart';
import '../bloc/bug_description_bloc.dart';
import '../bloc/bug_description_state.dart';

class BugDescriptionScreen extends StatelessWidget {
  const BugDescriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bug Description')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: BlocBuilder<BugDescriptionBloc, BugDescriptionState>(
            builder: (context, state) {
              return Text(
                'Step 2 of 3 — Bug Description',
                style: Theme.of(context).textTheme.bodyLarge,
              );
            },
          ),
        ),
      ),
    );
  }
}
