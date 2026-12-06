import 'package:flutter/material.dart';

import '../../../core/data/country_codes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/phone_input_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import 'country_picker_sheet.dart';

class PhoneContactField extends StatelessWidget {
  const PhoneContactField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.country,
    required this.digits,
    required this.errorText,
    required this.onCountrySelected,
    required this.onNumberChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final CountryCode country;
  final String digits;
  final String? errorText;
  final ValueChanged<CountryCode> onCountrySelected;
  final ValueChanged<String> onNumberChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasError = errorText != null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          button: true,
          label: country.semanticsLabel,
          child: Material(
            color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () async {
                FocusScope.of(context).unfocus();
                final picked = await showCountryPickerSheet(
                  context,
                  selected: country,
                );
                if (picked != null) onCountrySelected(picked);
              },
              child: ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 54),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                    border: Border.all(
                      color: hasError
                          ? colors.error
                          : colors.outline.withValues(alpha: 0.85),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        country.flagEmoji,
                        style: const TextStyle(fontSize: 18),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        country.dialCode,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: AppTextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            inputFormatters: [
              PhoneNumberInputFormatter(dialDigits: country.dialDigits),
            ],
            labelText: 'Contact number',
            hintText: '9876543210',
            helperText: 'Any number works for this demo.',
            isValid: Validators.validatePhoneNumber(digits) == null,
            errorText: errorText,
            onChanged: onNumberChanged,
            onSubmitted: (_) => onSubmitted(),
          ),
        ),
      ],
    );
  }
}
