import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_spacing.dart';
import 'app_field_affixes.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.labelText,
    required this.hintText,
    this.focusNode,
    this.prefixIcon,
    this.prefixChipText,
    this.helperText,
    this.errorText,
    this.isValid = false,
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
  final String? prefixChipText;
  final String? helperText;
  final String? errorText;
  final bool isValid;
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
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  FocusNode? _ownedFocus;
  bool _hasFocus = false;
  bool _hasText = false;

  FocusNode get _focus => widget.focusNode ?? (_ownedFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _hasFocus = _focus.hasFocus;
    _hasText = widget.controller.text.isNotEmpty;
    _focus.addListener(_onFocusChanged);
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    widget.controller.removeListener(_onTextChanged);
    _ownedFocus?.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted && _hasFocus != _focus.hasFocus) {
      setState(() => _hasFocus = _focus.hasFocus);
    }
  }

  void _onTextChanged() {
    final nonEmpty = widget.controller.text.isNotEmpty;
    if (mounted && _hasText != nonEmpty) setState(() => _hasText = nonEmpty);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final iconColor = widget.errorText != null
        ? colors.error
        : (_hasFocus ? colors.primary : colors.onSurfaceVariant);

    return TextField(
      controller: widget.controller,
      focusNode: _focus,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      autofillHints: widget.autofillHints,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      decoration: InputDecoration(
        labelText: widget.labelText,
        hintText: widget.hintText,
        helperText: widget.errorText == null ? widget.helperText : null,
        helperMaxLines: 2,
        alignLabelWithHint: widget.alignLabelWithHint,
        prefixIcon: (widget.prefixIcon != null || widget.prefixChipText != null)
            ? AppFieldPrefix(
                icon: widget.prefixIcon,
                chipText: widget.prefixChipText,
                iconColor: iconColor,
              )
            : null,
        suffixIcon: (_hasText || widget.isValid)
            ? AppFieldSuffix(
                hasText: _hasText,
                isValid: widget.isValid,
                hasError: widget.errorText != null,
                onClear: () {
                  widget.controller.clear();
                  widget.onChanged?.call('');
                },
              )
            : null,
        error: _buildError(theme, colors.error, disableAnim),
      ),
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
    );
  }

  Widget? _buildError(ThemeData theme, Color errorColor, bool disableAnim) {
    if (widget.errorText == null) return null;
    final text = Text(
      widget.errorText!,
      style: theme.textTheme.labelMedium?.copyWith(color: errorColor),
    );
    if (disableAnim) return text;
    return text
        .animate(key: ValueKey(widget.errorText))
        .fadeIn(duration: 200.ms)
        .slideY(begin: -0.15, end: 0);
  }
}

extension CardSpacingHelper on Widget {
  Widget withBottomGap([double gap = AppSpacing.md]) =>
      Padding(padding: EdgeInsets.only(bottom: gap), child: this);
}
