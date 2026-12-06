import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../feedback_form/bloc/feedback_form_bloc.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';
import '../../feedback_form/bloc/feedback_form_state.dart';
import 'bug_category_picker.dart';
import 'bug_form_extras.dart';

class BugDescriptionForm extends StatefulWidget {
  const BugDescriptionForm({super.key});

  @override
  State<BugDescriptionForm> createState() => _BugDescriptionFormState();
}

class _BugDescriptionFormState extends State<BugDescriptionForm> {
  static const int _titleSoftLimit = 80;
  static const int _descSoftLimit = 500;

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
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return BlocConsumer<FeedbackFormBloc, FeedbackFormState>(
      listenWhen: (prev, curr) =>
          prev.bugTitle != curr.bugTitle ||
          prev.description != curr.description,
      listener: (context, state) {
        if (state.bugTitle != _titleController.text) {
          _titleController.text = state.bugTitle;
        }
        if (state.description != _descriptionController.text) {
          _descriptionController.text = state.description;
        }
      },
      builder: (context, state) {
        final bloc = context.read<FeedbackFormBloc>();
        final hasTyped =
            state.bugTitle.isNotEmpty || state.description.isNotEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BugCategoryPicker(
              selectedCategory: state.category,
              errorText: state.errors.category,
              onSelected: (cat) => bloc.add(CategorySelected(cat)),
            ),
            const SizedBox(height: AppSpacing.md),
            AnimatedCrossFade(
              firstChild: const BugTipsHintCard(),
              secondChild: const SizedBox.shrink(),
              crossFadeState: hasTyped
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: disableAnim
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              sizeCurve: Curves.easeOutCubic,
            ),
            AppTextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              labelText: 'Bug or issue title',
              hintText: 'e.g. Crash when tapping Save',
              helperText:
                  'Short summary (${state.bugTitle.trim().length} / $_titleSoftLimit chars)',
              prefixIcon: Icons.title_rounded,
              isValid: Validators.validateBugTitle(state.bugTitle) == null,
              errorText: state.errors.bugTitle,
              onChanged: (v) => bloc.add(BugTitleChanged(v)),
              onSubmitted: (_) => _descriptionFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _descriptionController,
              focusNode: _descriptionFocus,
              minLines: 5,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.newline,
              keyboardType: TextInputType.multiline,
              scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 180),
              labelText: 'Detailed description',
              hintText:
                  'Describe steps to reproduce, expected vs. actual result...',
              alignLabelWithHint: true,
              prefixIcon: Icons.notes_rounded,
              isValid:
                  Validators.validateBugDescription(state.description) == null,
              errorText: state.errors.description,
              onChanged: (v) => bloc.add(BugDescriptionChanged(v)),
            ),
            const SizedBox(height: AppSpacing.xs),
            DescriptionCounterRow(
              length: state.description.trim().length,
              softLimit: _descSoftLimit,
            ),
          ],
        );
      },
    );
  }
}
