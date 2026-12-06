import 'package:image_picker/image_picker.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/app_logger.dart';
import '../../../data/models/feedback_entry.dart';
import '../../../data/models/media_item.dart';
import '../../../data/models/submission_summary.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/device_service.dart';
import '../../../data/services/media_service.dart';
import 'feedback_form_event.dart';
import 'feedback_form_state.dart';
import 'feedback_media_helper.dart';

Future<MediaItem?> pickMediaByKind(
  MediaService mediaService,
  MediaPickKind kind,
) {
  return switch (kind) {
    MediaPickKind.galleryImage => mediaService.pickImage(
      source: ImageSource.gallery,
    ),
    MediaPickKind.cameraImage => mediaService.pickImage(
      source: ImageSource.camera,
    ),
    MediaPickKind.galleryVideo => mediaService.pickVideo(
      source: ImageSource.gallery,
    ),
  };
}

Future<int> loadTodayCountForOwner({
  required AuthService authService,
  required FeedbackRepository feedbackRepository,
}) async {
  final email = authService.currentUserEmail;
  if (email == null || email.isEmpty) return 0;
  try {
    return await feedbackRepository.countToday(email);
  } catch (_) {
    return 0;
  }
}

class FeedbackSaveResult {
  const FeedbackSaveResult({
    required this.id,
    required this.savedMedia,
    required this.summary,
    required this.entriesToday,
  });

  final int id;
  final List<MediaItem> savedMedia;
  final SubmissionSummary summary;
  final int entriesToday;
}

Future<FeedbackFormState> runFeedbackSubmission({
  required FeedbackFormState state,
  required int attemptNumber,
  required MediaService mediaService,
  required DeviceService deviceService,
  required AuthService authService,
  required FeedbackRepository feedbackRepository,
  void Function(String label, double? progress)? onProgress,
}) async {
  try {
    final result = await persistFeedbackForm(
      state: state,
      mediaService: mediaService,
      deviceService: deviceService,
      authService: authService,
      feedbackRepository: feedbackRepository,
      onProgress: onProgress,
    );
    return state.copyWith(
      attemptCount: attemptNumber,
      mediaItems: result.savedMedia,
      entriesToday: result.entriesToday,
      submissionStatus: SubmissionSuccess(
        submissionId: result.id,
        attemptNumber: attemptNumber,
        summary: result.summary,
      ),
    );
  } on AppFailure catch (failure) {
    AppLogger.form('FeedbackSubmitted failure code=${failure.code}');
    return state.copyWith(
      attemptCount: attemptNumber,
      submissionStatus: SubmissionFailure(
        failure: failure,
        attemptNumber: attemptNumber,
      ),
    );
  } catch (_) {
    const failure = AppFailure(
      'Could not save feedback. Tap Retry to try again.',
    );
    AppLogger.form('FeedbackSubmitted failure code=unexpected');
    return state.copyWith(
      attemptCount: attemptNumber,
      submissionStatus: SubmissionFailure(
        failure: failure,
        attemptNumber: attemptNumber,
      ),
    );
  }
}

Future<FeedbackSaveResult> persistFeedbackForm({
  required FeedbackFormState state,
  required MediaService mediaService,
  required DeviceService deviceService,
  required AuthService authService,
  required FeedbackRepository feedbackRepository,
  void Function(String label, double? progress)? onProgress,
}) async {
  final ownerEmail = authService.currentUserEmail;
  if (ownerEmail == null || ownerEmail.isEmpty) {
    throw const AppFailure(
      'Device owner must be signed in to submit feedback.',
      code: 'unauthenticated',
    );
  }

  final savedMedia = await saveStagedMediaAttachments(
    items: state.mediaItems,
    mediaService: mediaService,
    onProgress: onProgress,
  );

  final device = state.deviceModel.isNotEmpty
      ? state.deviceModel
      : await deviceService.getDeviceModel();
  final category = state.category?.trim() ?? 'Other';
  final entry = FeedbackEntry(
    ownerEmail: ownerEmail,
    userName: state.userName.trim(),
    userEmail: state.userEmail.trim(),
    userContact: state.userContact.trim(),
    category: category,
    bugTitle: state.bugTitle.trim(),
    description: state.description.trim(),
    deviceModel: device,
    mediaPaths: savedMedia.map((item) => item.uri).toList(),
    createdAt: DateTime.now(),
  );

  final id = await feedbackRepository.insertFeedback(
    entry,
    mediaItems: savedMedia,
  );
  final verified = await feedbackRepository.getFeedbackById(id);
  final verifiedMediaCount = verified?.mediaPaths.length ?? 0;
  final matches = verified != null && verifiedMediaCount == savedMedia.length;
  AppLogger.db(
    'read-back id=$id match=$matches media=$verifiedMediaCount/${savedMedia.length} '
    'owner=${AppLogger.maskEmail(ownerEmail)}',
  );

  final todayCount = await feedbackRepository.countToday(ownerEmail);
  return FeedbackSaveResult(
    id: id,
    savedMedia: savedMedia,
    entriesToday: todayCount,
    summary: SubmissionSummary(
      feedbackId: id,
      userName: entry.userName,
      category: category,
      mediaCount: savedMedia.length,
    ),
  );
}
