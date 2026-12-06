import 'package:equatable/equatable.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/media_item.dart';
import '../../../data/models/submission_summary.dart';
import 'feedback_form_errors.dart';

sealed class SubmissionStatus extends Equatable {
  const SubmissionStatus();

  @override
  List<Object?> get props => [];
}

final class SubmissionIdle extends SubmissionStatus {
  const SubmissionIdle();
}

final class SubmissionInProgress extends SubmissionStatus {
  const SubmissionInProgress(
    this.attemptNumber, {
    this.progressLabel,
    this.progressValue,
  });

  final int attemptNumber;
  final String? progressLabel;
  final double? progressValue;

  @override
  List<Object?> get props => [attemptNumber, progressLabel, progressValue];
}

final class SubmissionSuccess extends SubmissionStatus {
  const SubmissionSuccess({
    required this.submissionId,
    required this.attemptNumber,
    required this.summary,
  });

  final int submissionId;
  final int attemptNumber;
  final SubmissionSummary summary;

  @override
  List<Object?> get props => [submissionId, attemptNumber, summary];
}

final class SubmissionFailure extends SubmissionStatus {
  const SubmissionFailure({required this.failure, required this.attemptNumber});

  final AppFailure failure;
  final int attemptNumber;

  @override
  List<Object?> get props => [failure, attemptNumber];
}

final class FeedbackFormState extends Equatable {
  const FeedbackFormState({
    this.userName = '',
    this.userEmail = '',
    this.userContact = '',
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
