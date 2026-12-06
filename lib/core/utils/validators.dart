abstract final class Validators {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? validateName(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Name is required.';
    if (trimmed.length < 2) return 'Enter at least 2 characters.';
    return null;
  }

  static String? validateEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Email address is required.';
    if (!_emailRegex.hasMatch(trimmed)) return 'Enter a valid email address.';
    return null;
  }

  static String? validateContact(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Contact number is required.';
    final digitsOnly = trimmed.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
    if (!RegExp(r'^\d{4,15}$').hasMatch(digitsOnly)) {
      return 'Enter 4 to 15 digits.';
    }
    return null;
  }

  static String? validatePhoneNumber(String digits) {
    final clean = digits.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return 'Contact number is required.';
    if (clean.length < 4 || clean.length > 15) {
      return 'Enter 4 to 15 digits.';
    }
    return null;
  }

  static String? validateBugTitle(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Bug title is required.';
    if (trimmed.length < 3) return 'Enter at least 3 characters.';
    return null;
  }

  static String? validateBugDescription(String value, {int minLength = 10}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Description is required.';
    if (trimmed.length < minLength) {
      return 'Enter at least $minLength characters (${trimmed.length}/$minLength).';
    }
    return null;
  }
}
