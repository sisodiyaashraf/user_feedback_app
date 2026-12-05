import 'package:equatable/equatable.dart';

class SubmissionSummary extends Equatable {
  const SubmissionSummary({
    required this.feedbackId,
    required this.userName,
    required this.category,
    required this.mediaCount,
  });

  final int feedbackId;
  final String userName;
  final String category;
  final int mediaCount;

  @override
  List<Object?> get props => [feedbackId, userName, category, mediaCount];
}
