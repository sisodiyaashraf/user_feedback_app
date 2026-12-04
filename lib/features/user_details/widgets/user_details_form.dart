import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/animated_primary_button.dart';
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
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              decoration: InputDecoration(
                labelText: 'Full name',
                hintText: 'e.g. Alex Morgan',
                prefixIcon: const Icon(Icons.person_outline_rounded),
                errorText: state.errors.name,
              ),
              onChanged: (v) => bloc.add(UserNameChanged(v)),
              onSubmitted: (_) => _emailFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _emailController,
              focusNode: _emailFocus,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: 'Email address',
                hintText: 'alex@company.com',
                prefixIcon: const Icon(Icons.mail_outline_rounded),
                errorText: state.errors.email,
              ),
              onChanged: (v) => bloc.add(UserEmailChanged(v)),
              onSubmitted: (_) => _contactFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _contactController,
              focusNode: _contactFocus,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.telephoneNumber],
              decoration: InputDecoration(
                labelText: 'Contact number',
                hintText: '+1 555 234 5678',
                prefixIcon: const Icon(Icons.phone_outlined),
                errorText: state.errors.contact,
              ),
              onChanged: (v) => bloc.add(UserContactChanged(v)),
              onSubmitted: (_) => bloc.add(const UserDetailsSubmitted()),
            ),
            const SizedBox(height: AppSpacing.lg),
            AnimatedPrimaryButton(
              label: 'Continue',
              icon: Icons.arrow_forward_rounded,
              onPressed: () => bloc.add(const UserDetailsSubmitted()),
            ),
          ],
        );
      },
    );
  }
}
