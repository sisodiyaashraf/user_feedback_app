import '../../../core/utils/validators.dart';
import 'feedback_form_errors.dart';
import 'feedback_form_state.dart';

FeedbackFormErrors? validateUserDetailsStep(FeedbackFormState state) {
  final nameErr = Validators.validateName(state.userName);
  final emailErr = Validators.validateEmail(state.userEmail);
  final contactErr = Validators.validateContact(state.userContact);
  if (nameErr == null && emailErr == null && contactErr == null) return null;
  return state.errors.copyWith(
    name: nameErr,
    clearName: nameErr == null,
    email: emailErr,
    clearEmail: emailErr == null,
    contact: contactErr,
    clearContact: contactErr == null,
  );
}

FeedbackFormErrors? validateBugDescriptionStep(FeedbackFormState state) {
  final categoryErr =
      (state.category == null || state.category!.trim().isEmpty)
          ? 'Please select a category.'
          : null;
  final titleErr = Validators.validateBugTitle(state.bugTitle);
  final descErr = Validators.validateBugDescription(state.description);
  if (categoryErr == null && titleErr == null && descErr == null) return null;
  return state.errors.copyWith(
    category: categoryErr,
    clearCategory: categoryErr == null,
    bugTitle: titleErr,
    clearBugTitle: titleErr == null,
    description: descErr,
    clearDescription: descErr == null,
  );
}
