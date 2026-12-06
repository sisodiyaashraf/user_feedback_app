import 'package:equatable/equatable.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/submission_summary.dart';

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
