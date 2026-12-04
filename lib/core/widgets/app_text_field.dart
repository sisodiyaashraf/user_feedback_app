import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_spacing.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.labelText,
    required this.hintText,
    this.focusNode,
    this.prefixIcon,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.minLines,
    this.maxLines = 1,
    this.alignLabelWithHint = false,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String labelText;
  final String hintText;
  final IconData? prefixIcon;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final int? minLines;
  final int maxLines;
  final bool alignLabelWithHint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      autofillHints: autofillHints,
      minLines: minLines,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        alignLabelWithHint: alignLabelWithHint,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
        error: errorText == null
            ? null
            : Text(
                errorText!,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: errorColor,
                ),
              )
                .animate(key: ValueKey(errorText))
                .fadeIn(duration: 200.ms)
                .slideY(begin: -0.15, end: 0),
      ),
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }
}

extension CardSpacingHelper on Widget {
  Widget withBottomGap([double gap = AppSpacing.md]) {
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: this,
    );
  }
}
