import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../feedback_form/bloc/feedback_form_state.dart';

class BugCategoryPicker extends StatelessWidget {
  const BugCategoryPicker({
    super.key,
    required this.selectedCategory,
    required this.onSelected,
    this.errorText,
  });

  final String? selectedCategory;
  final ValueChanged<String> onSelected;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Category',
          style: theme.textTheme.labelMedium?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: FeedbackFormState.categories.map((category) {
            final isSelected = selectedCategory == category;
            return ChoiceChip(
              label: Text(category),
              selected: isSelected,
              showCheckmark: false,
              selectedColor: colors.primaryContainer,
              backgroundColor: colors.surfaceContainerHighest,
              side: BorderSide(
                color: isSelected ? colors.primary : Colors.transparent,
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              labelStyle: theme.textTheme.labelMedium?.copyWith(
                color: isSelected ? colors.primary : colors.onSurface,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
              onSelected: (_) {
                HapticFeedback.selectionClick();
                onSelected(category);
              },
            );
          }).toList(),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            errorText!,
            style: theme.textTheme.labelMedium?.copyWith(color: colors.error),
          ),
        ],
      ],
    );
  }
}
