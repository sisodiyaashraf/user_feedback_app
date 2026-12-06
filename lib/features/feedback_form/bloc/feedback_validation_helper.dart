import '../../../core/utils/app_logger.dart';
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
    UserContactChanged(:final value) => state.copyWith(
      userContact: value,
      errors: state.errors.copyWith(clearContact: true),
    ),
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

FeedbackFormState runUserDetailsValidation(FeedbackFormState state) {
  final nameErr = Validators.validateName(state.userName);
  final emailErr = Validators.validateEmail(state.userEmail);
  final contactErr = Validators.validateContact(state.userContact);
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
