import 'package:equatable/equatable.dart';

import '../../../data/models/media_item.dart';
import 'feedback_form_errors.dart';

enum FeedbackSubmissionStatus { idle, submitting, success, failure }

final class FeedbackFormState extends Equatable {
  const FeedbackFormState({
    this.userName = '',
    this.userEmail = '',
    this.userContact = '',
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
    this.submissionStatus = FeedbackSubmissionStatus.idle,
    this.submissionError,
    this.lastSavedFeedbackId,
  });

  static const int maxMediaCount = 5;

  final String userName;
  final String userEmail;
  final String userContact;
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
  final FeedbackSubmissionStatus submissionStatus;
  final String? submissionError;
  final int? lastSavedFeedbackId;

  bool get canAddMoreMedia => mediaItems.length < maxMediaCount;

  FeedbackFormState copyWith({
    String? userName,
    String? userEmail,
    String? userContact,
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
    FeedbackSubmissionStatus? submissionStatus,
    String? submissionError,
    bool clearSubmissionError = false,
    int? lastSavedFeedbackId,
  }) {
    return FeedbackFormState(
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userContact: userContact ?? this.userContact,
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
      submissionStatus: submissionStatus ?? this.submissionStatus,
      submissionError: clearSubmissionError
          ? null
          : (submissionError ?? this.submissionError),
      lastSavedFeedbackId: lastSavedFeedbackId ?? this.lastSavedFeedbackId,
    );
  }

  @override
  List<Object?> get props => [
    userName,
    userEmail,
    userContact,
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
    submissionStatus,
    submissionError,
    lastSavedFeedbackId,
  ];
}
