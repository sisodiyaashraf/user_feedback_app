import 'package:equatable/equatable.dart';

import '../../../data/models/media_item.dart';
import 'feedback_form_errors.dart';
import 'submission_status.dart';

export 'submission_status.dart';

final class FeedbackFormState extends Equatable {
  const FeedbackFormState({
    this.userName = '',
    this.userEmail = '',
    this.userContact = '',
    this.countryIso = '',
    this.dialCode = '+91',
    this.phoneNumber = '',
    this.category,
    this.bugTitle = '',
    this.description = '',
    this.deviceModel = '',
    this.entriesToday = 0,
    this.mediaItems = const [],
    this.errors = const FeedbackFormErrors(),
    this.userDetailsValidTick = 0,
    this.bugDescriptionValidTick = 0,
    this.mediaPickError,
    this.isPickingMedia = false,
    this.attemptCount = 0,
    this.submissionStatus = const SubmissionIdle(),
  });

  static const int maxMediaCount = 5;
  static const List<String> categories = [
    'UI Bug',
    'Crash',
    'Performance',
    'Login',
    'Other',
  ];

  final String userName;
  final String userEmail;
  final String userContact;
  final String countryIso;
  final String dialCode;
  final String phoneNumber;
  final String? category;
  final String bugTitle;
  final String description;
  final String deviceModel;
  final int entriesToday;
  final List<MediaItem> mediaItems;
  final FeedbackFormErrors errors;
  final int userDetailsValidTick;
  final int bugDescriptionValidTick;
  final String? mediaPickError;
  final bool isPickingMedia;
  final int attemptCount;
  final SubmissionStatus submissionStatus;

  bool get canAddMoreMedia => mediaItems.length < maxMediaCount;

  FeedbackFormState copyWith({
    String? userName,
    String? userEmail,
    String? userContact,
    String? countryIso,
    String? dialCode,
    String? phoneNumber,
    String? category,
    String? bugTitle,
    String? description,
    String? deviceModel,
    int? entriesToday,
    List<MediaItem>? mediaItems,
    FeedbackFormErrors? errors,
    int? userDetailsValidTick,
    int? bugDescriptionValidTick,
    String? mediaPickError,
    bool clearMediaPickError = false,
    bool? isPickingMedia,
    int? attemptCount,
    SubmissionStatus? submissionStatus,
  }) {
    return FeedbackFormState(
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userContact: userContact ?? this.userContact,
      countryIso: countryIso ?? this.countryIso,
      dialCode: dialCode ?? this.dialCode,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      category: category ?? this.category,
      bugTitle: bugTitle ?? this.bugTitle,
      description: description ?? this.description,
      deviceModel: deviceModel ?? this.deviceModel,
      entriesToday: entriesToday ?? this.entriesToday,
      mediaItems: List<MediaItem>.unmodifiable(mediaItems ?? this.mediaItems),
      errors: errors ?? this.errors,
      userDetailsValidTick: userDetailsValidTick ?? this.userDetailsValidTick,
      bugDescriptionValidTick:
          bugDescriptionValidTick ?? this.bugDescriptionValidTick,
      mediaPickError: clearMediaPickError
          ? null
          : (mediaPickError ?? this.mediaPickError),
      isPickingMedia: isPickingMedia ?? this.isPickingMedia,
      attemptCount: attemptCount ?? this.attemptCount,
      submissionStatus: submissionStatus ?? this.submissionStatus,
    );
  }

  @override
  List<Object?> get props => [
    userName,
    userEmail,
    userContact,
    countryIso,
    dialCode,
    phoneNumber,
    category,
    bugTitle,
    description,
    deviceModel,
    entriesToday,
    mediaItems,
    errors,
    userDetailsValidTick,
    bugDescriptionValidTick,
    mediaPickError,
    isPickingMedia,
    attemptCount,
    submissionStatus,
  ];
}
