import 'package:equatable/equatable.dart';

final class FeedbackFormErrors extends Equatable {
  const FeedbackFormErrors({
    this.name,
    this.email,
    this.contact,
    this.category,
    this.bugTitle,
    this.description,
  });

  final String? name;
  final String? email;
  final String? contact;
  final String? category;
  final String? bugTitle;
  final String? description;

  FeedbackFormErrors copyWith({
    String? name,
    bool clearName = false,
    String? email,
    bool clearEmail = false,
    String? contact,
    bool clearContact = false,
    String? category,
    bool clearCategory = false,
    String? bugTitle,
    bool clearBugTitle = false,
    String? description,
    bool clearDescription = false,
  }) {
    return FeedbackFormErrors(
      name: clearName ? null : (name ?? this.name),
      email: clearEmail ? null : (email ?? this.email),
      contact: clearContact ? null : (contact ?? this.contact),
      category: clearCategory ? null : (category ?? this.category),
      bugTitle: clearBugTitle ? null : (bugTitle ?? this.bugTitle),
      description: clearDescription ? null : (description ?? this.description),
    );
  }

  @override
  List<Object?> get props => [
    name,
    email,
    contact,
    category,
    bugTitle,
    description,
  ];
}
