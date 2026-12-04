import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_spacing.dart';
import '../bloc/media_collection_bloc.dart';
import '../bloc/media_collection_state.dart';

class MediaCollectionScreen extends StatelessWidget {
  const MediaCollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Media Attachments')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: BlocBuilder<MediaCollectionBloc, MediaCollectionState>(
            builder: (context, state) {
              return Text(
                'Step 3 of 3 — ${state.attachmentPaths.length} attachment(s)',
                style: Theme.of(context).textTheme.bodyLarge,
              );
            },
          ),
        ),
      ),
    );
  }
}
