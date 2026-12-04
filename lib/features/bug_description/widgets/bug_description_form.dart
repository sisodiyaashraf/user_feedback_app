import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/animated_primary_button.dart';
import '../../feedback_form/bloc/feedback_form_bloc.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';
import '../../feedback_form/bloc/feedback_form_state.dart';

class BugDescriptionForm extends StatefulWidget {
  const BugDescriptionForm({super.key});

  @override
  State<BugDescriptionForm> createState() => _BugDescriptionFormState();
}

class _BugDescriptionFormState extends State<BugDescriptionForm> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  final FocusNode _descriptionFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final state = context.read<FeedbackFormBloc>().state;
    _titleController = TextEditingController(text: state.bugTitle);
    _descriptionController = TextEditingController(text: state.description);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _descriptionFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FeedbackFormBloc, FeedbackFormState>(
      listenWhen: (prev, curr) =>
          prev.bugTitle != curr.bugTitle || prev.description != curr.description,
      listener: (context, state) {
        if (state.bugTitle.isEmpty && _titleController.text.isNotEmpty) {
          _titleController.clear();
        }
        if (state.description.isEmpty && _descriptionController.text.isNotEmpty) {
          _descriptionController.clear();
        }
      },
      builder: (context, state) {
        final bloc = context.read<FeedbackFormBloc>();
        final trimmedLen = state.description.trim().length;
        final meetsMin = trimmedLen >= 10;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Bug or issue title',
                hintText: 'e.g. Crash when tapping Save',
                prefixIcon: const Icon(Icons.title_rounded),
                errorText: state.errors.bugTitle,
              ),
              onChanged: (v) => bloc.add(BugTitleChanged(v)),
              onSubmitted: (_) => _descriptionFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _descriptionController,
              focusNode: _descriptionFocus,
              minLines: 4,
              maxLines: 7,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                labelText: 'Detailed description',
                hintText: 'Describe steps to reproduce, expected vs. actual behavior...',
                alignLabelWithHint: true,
                errorText: state.errors.description,
              ),
              onChanged: (v) => bloc.add(BugDescriptionChanged(v)),
            ),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '$trimmedLen chars (min 10)',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: meetsMin ? AppColors.success : null,
                  fontWeight: meetsMin ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AnimatedPrimaryButton(
              label: 'Continue to Media',
              icon: Icons.arrow_forward_rounded,
              onPressed: () => bloc.add(const BugDescriptionSubmitted()),
            ),
          ],
        );
      },
    );
  }
}
