import '../../../core/data/country_codes.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/phone_input_formatter.dart';
import '../../../core/utils/validators.dart';
import 'feedback_form_event.dart';
import 'feedback_form_state.dart';

FeedbackFormState reduceFormFieldEvent(
  FeedbackFormState state,
  FeedbackFormEvent event,
) {
  return switch (event) {
    UserNameChanged(:final value) => state.copyWith(
      userName: value,
      errors: state.errors.copyWith(clearName: true),
    ),
    UserEmailChanged(:final value) => state.copyWith(
      userEmail: value,
      errors: state.errors.copyWith(clearEmail: true),
    ),
    PhoneCountryChanged(:final country) => state.copyWith(
      countryIso: country.iso,
      dialCode: country.dialCode,
      userContact: formatContactForStorage(country.dialCode, state.phoneNumber),
      errors: state.errors.copyWith(clearContact: true),
    ),
    PhoneNumberChanged(:final value) => _reducePhoneNumber(state, value),
    UserContactChanged(:final value) => _reduceLegacyContact(state, value),
    CategorySelected(:final value) => state.copyWith(
      category: value,
      errors: state.errors.copyWith(clearCategory: true),
    ),
    BugTitleChanged(:final value) => state.copyWith(
      bugTitle: value,
      errors: state.errors.copyWith(clearBugTitle: true),
    ),
    BugDescriptionChanged(:final value) => state.copyWith(
      description: value,
      errors: state.errors.copyWith(clearDescription: true),
    ),
    _ => state,
  };
}

FeedbackFormState _reducePhoneNumber(FeedbackFormState state, String raw) {
  final dialDigits = state.dialCode.replaceAll('+', '');
  final digits = normalizePhoneInput(raw, dialDigits);
  return state.copyWith(
    phoneNumber: digits,
    userContact: formatContactForStorage(state.dialCode, digits),
    errors: state.errors.copyWith(clearContact: true),
  );
}

FeedbackFormState _reduceLegacyContact(FeedbackFormState state, String raw) {
  final trimmed = raw.trim();
  if (trimmed.startsWith('+') && trimmed.contains(' ')) {
    final spaceIdx = trimmed.indexOf(' ');
    final codePart = trimmed.substring(0, spaceIdx);
    final rest = trimmed.substring(spaceIdx + 1);
    final matched = countryByDialCode(codePart);
    final dial = matched?.dialCode ?? codePart;
    final digits = normalizePhoneInput(rest, dial.replaceAll('+', ''));
    return state.copyWith(
      countryIso: matched?.iso ?? state.countryIso,
      dialCode: dial,
      phoneNumber: digits,
      userContact: formatContactForStorage(dial, digits),
      errors: state.errors.copyWith(clearContact: true),
    );
  }
  return _reducePhoneNumber(state, raw);
}

FeedbackFormState runUserDetailsValidation(FeedbackFormState state) {
  final nameErr = Validators.validateName(state.userName);
  final emailErr = Validators.validateEmail(state.userEmail);
  final phoneValue = state.phoneNumber.isNotEmpty
      ? state.phoneNumber
      : state.userContact;
  final contactErr = Validators.validatePhoneNumber(phoneValue);
  if (nameErr != null || emailErr != null || contactErr != null) {
    return state.copyWith(
      errors: state.errors.copyWith(
        name: nameErr,
        clearName: nameErr == null,
        email: emailErr,
        clearEmail: emailErr == null,
        contact: contactErr,
        clearContact: contactErr == null,
      ),
    );
  }
  AppLogger.form('UserDetailsSubmitted valid');
  return state.copyWith(
    errors: state.errors.copyWith(
      clearName: true,
      clearEmail: true,
      clearContact: true,
    ),
    userDetailsValidTick: state.userDetailsValidTick + 1,
  );
}

FeedbackFormState runBugDescriptionValidation(FeedbackFormState state) {
  final categoryErr = (state.category == null || state.category!.trim().isEmpty)
      ? 'Please select a category.'
      : null;
  final titleErr = Validators.validateBugTitle(state.bugTitle);
  final descErr = Validators.validateBugDescription(state.description);
  if (categoryErr != null || titleErr != null || descErr != null) {
    return state.copyWith(
      errors: state.errors.copyWith(
        category: categoryErr,
        clearCategory: categoryErr == null,
        bugTitle: titleErr,
        clearBugTitle: titleErr == null,
        description: descErr,
        clearDescription: descErr == null,
      ),
    );
  }
  AppLogger.form('BugDescriptionSubmitted category=${state.category}');
  return state.copyWith(
    errors: state.errors.copyWith(
      clearCategory: true,
      clearBugTitle: true,
      clearDescription: true,
    ),
    bugDescriptionValidTick: state.bugDescriptionValidTick + 1,
  );
}
