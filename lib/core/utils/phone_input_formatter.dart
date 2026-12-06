import 'package:flutter/services.dart';

String normalizePhoneInput(String raw, String dialDigits) {
  var compact = raw.replaceAll(RegExp(r'[\s\-\.\(\)]'), '');
  if (dialDigits.isNotEmpty) {
    if (compact.startsWith('+$dialDigits')) {
      compact = compact.substring(1 + dialDigits.length);
    } else if (compact.startsWith('00$dialDigits')) {
      compact = compact.substring(2 + dialDigits.length);
    }
  }
  return compact.replaceAll(RegExp(r'\D'), '');
}

String formatContactForStorage(String dialCode, String digits) {
  final cleanDigits = digits.replaceAll(RegExp(r'\D'), '');
  if (cleanDigits.isEmpty) return '';
  final prefix = dialCode.startsWith('+') ? dialCode : '+$dialCode';
  return '$prefix $cleanDigits';
}

class PhoneNumberInputFormatter extends TextInputFormatter {
  const PhoneNumberInputFormatter({required this.dialDigits});

  final String dialDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final normalized = normalizePhoneInput(newValue.text, dialDigits);
    final clipped = normalized.length > 15
        ? normalized.substring(0, 15)
        : normalized;
    return TextEditingValue(
      text: clipped,
      selection: TextSelection.collapsed(offset: clipped.length),
    );
  }
}
