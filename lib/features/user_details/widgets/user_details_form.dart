import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../feedback_form/bloc/feedback_form_bloc.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';
import '../../feedback_form/bloc/feedback_form_state.dart';

class UserDetailsForm extends StatefulWidget {
  const UserDetailsForm({super.key});

  @override
  State<UserDetailsForm> createState() => _UserDetailsFormState();
}

class _UserDetailsFormState extends State<UserDetailsForm> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _contactController;
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _contactFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final state = context.read<FeedbackFormBloc>().state;
    _nameController = TextEditingController(text: state.userName);
    _emailController = TextEditingController(text: state.userEmail);
    _contactController = TextEditingController(text: state.userContact);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    _emailFocus.dispose();
    _contactFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FeedbackFormBloc, FeedbackFormState>(
      listenWhen: (prev, curr) =>
          prev.userName != curr.userName ||
          prev.userEmail != curr.userEmail ||
          prev.userContact != curr.userContact,
      listener: (context, state) {
        if (state.userName.isEmpty && _nameController.text.isNotEmpty) {
          _nameController.clear();
        }
        if (state.userEmail.isEmpty && _emailController.text.isNotEmpty) {
          _emailController.clear();
        }
        if (state.userContact.isEmpty && _contactController.text.isNotEmpty) {
          _contactController.clear();
        }
      },
      builder: (context, state) {
        final bloc = context.read<FeedbackFormBloc>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              labelText: 'Full name',
              hintText: 'e.g. Alex Morgan',
              helperText: 'Name of the person reporting this feedback',
              prefixIcon: Icons.person_outline_rounded,
              isValid: Validators.validateName(state.userName) == null,
              errorText: state.errors.name,
              onChanged: (v) => bloc.add(UserNameChanged(v)),
              onSubmitted: (_) => _emailFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _emailController,
              focusNode: _emailFocus,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              labelText: 'Email address',
              hintText: 'alex@company.com',
              helperText: 'Used for follow-up questions',
              prefixIcon: Icons.mail_outline_rounded,
              isValid: Validators.validateEmail(state.userEmail) == null,
              errorText: state.errors.email,
              onChanged: (v) => bloc.add(UserEmailChanged(v)),
              onSubmitted: (_) => _contactFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _contactController,
              focusNode: _contactFocus,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.telephoneNumber],
              labelText: 'Contact number',
              hintText: '555 234 5678',
              helperText: '7 to 15 digits with optional country code',
              prefixIcon: Icons.phone_outlined,
              prefixChipText: '+1',
              isValid: Validators.validateContact(state.userContact) == null,
              errorText: state.errors.contact,
              onChanged: (v) => bloc.add(UserContactChanged(v)),
              onSubmitted: (_) => bloc.add(const UserDetailsSubmitted()),
            ),
          ],
        );
      },
    );
  }
}
