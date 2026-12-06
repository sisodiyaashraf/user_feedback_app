import 'package:equatable/equatable.dart';

import '../../../core/data/country_code.dart';
import '../../../data/models/media_item.dart';

enum MediaPickKind { galleryImage, cameraImage, galleryVideo }

sealed class FeedbackFormEvent extends Equatable {
  const FeedbackFormEvent();

  @override
  List<Object?> get props => [];
}

final class FeedbackFormStarted extends FeedbackFormEvent {
  const FeedbackFormStarted();
}

final class UserNameChanged extends FeedbackFormEvent {
  const UserNameChanged(this.value);
  final String value;
  @override
  List<Object?> get props => [value];
}

final class UserEmailChanged extends FeedbackFormEvent {
  const UserEmailChanged(this.value);
  final String value;
  @override
  List<Object?> get props => [value];
}

final class UserContactChanged extends FeedbackFormEvent {
  const UserContactChanged(this.value);
  final String value;
  @override
  List<Object?> get props => [value];
}

final class PhoneCountryChanged extends FeedbackFormEvent {
  const PhoneCountryChanged(this.country);
  final CountryCode country;
  @override
  List<Object?> get props => [country.iso, country.dialCode];
}

final class PhoneNumberChanged extends FeedbackFormEvent {
  const PhoneNumberChanged(this.value);
  final String value;
  @override
  List<Object?> get props => [value];
}

final class CategorySelected extends FeedbackFormEvent {
  const CategorySelected(this.value);
  final String value;
  @override
  List<Object?> get props => [value];
}

final class BugTitleChanged extends FeedbackFormEvent {
  const BugTitleChanged(this.value);
  final String value;
  @override
  List<Object?> get props => [value];
}

final class BugDescriptionChanged extends FeedbackFormEvent {
  const BugDescriptionChanged(this.value);
  final String value;
  @override
  List<Object?> get props => [value];
}

final class MediaPickRequested extends FeedbackFormEvent {
  const MediaPickRequested(this.kind);
  final MediaPickKind kind;
  @override
  List<Object?> get props => [kind];
}

final class MediaAdded extends FeedbackFormEvent {
  const MediaAdded(this.item);
  final MediaItem item;
  @override
  List<Object?> get props => [item];
}

final class MediaRemoved extends FeedbackFormEvent {
  const MediaRemoved(this.index);
  final int index;
  @override
  List<Object?> get props => [index];
}

final class UserDetailsSubmitted extends FeedbackFormEvent {
  const UserDetailsSubmitted();
}

final class BugDescriptionSubmitted extends FeedbackFormEvent {
  const BugDescriptionSubmitted();
}

final class FeedbackSubmitted extends FeedbackFormEvent {
  const FeedbackSubmitted();
}

final class FeedbackFormReset extends FeedbackFormEvent {
  const FeedbackFormReset();
}

final class FormRouteChanged extends FeedbackFormEvent {
  const FormRouteChanged(this.route);
  final String route;
  @override
  List<Object?> get props => [route];
}

final class MediaLostDataChecked extends FeedbackFormEvent {
  const MediaLostDataChecked({this.clearStalePicking = false});
  final bool clearStalePicking;
  @override
  List<Object?> get props => [clearStalePicking];
}
