import 'package:image_picker/image_picker.dart';

import '../../../core/utils/validators.dart';
import '../../../data/models/feedback_entry.dart';
import '../../../data/models/media_item.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/device_service.dart';
import '../../../data/services/media_service.dart';
import 'feedback_form_errors.dart';
import 'feedback_form_event.dart';
import 'feedback_form_state.dart';

FeedbackFormErrors? validateUserDetailsStep(FeedbackFormState state) {
  final nameErr = Validators.validateName(state.userName);
  final emailErr = Validators.validateEmail(state.userEmail);
  final contactErr = Validators.validateContact(state.userContact);
  if (nameErr == null && emailErr == null && contactErr == null) return null;
  return state.errors.copyWith(
    name: nameErr,
    clearName: nameErr == null,
    email: emailErr,
    clearEmail: emailErr == null,
    contact: contactErr,
    clearContact: contactErr == null,
  );
}

FeedbackFormErrors? validateBugDescriptionStep(FeedbackFormState state) {
  final categoryErr =
      (state.category == null || state.category!.trim().isEmpty)
          ? 'Please select a category.'
          : null;
  final titleErr = Validators.validateBugTitle(state.bugTitle);
  final descErr = Validators.validateBugDescription(state.description);
  if (categoryErr == null && titleErr == null && descErr == null) return null;
  return state.errors.copyWith(
    category: categoryErr,
    clearCategory: categoryErr == null,
    bugTitle: titleErr,
    clearBugTitle: titleErr == null,
    description: descErr,
    clearDescription: descErr == null,
  );
}

Future<MediaItem?> pickMediaByKind(MediaService mediaService, MediaPickKind kind) {
  return switch (kind) {
    MediaPickKind.galleryImage =>
      mediaService.pickImage(source: ImageSource.gallery),
    MediaPickKind.cameraImage =>
      mediaService.pickImage(source: ImageSource.camera),
    MediaPickKind.galleryVideo =>
      mediaService.pickVideo(source: ImageSource.gallery),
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
  const FeedbackSaveResult({required this.id, required this.savedMedia});

  final int id;
  final List<MediaItem> savedMedia;
}

Future<FeedbackSaveResult> persistFeedbackForm({
  required FeedbackFormState state,
  required MediaService mediaService,
  required DeviceService deviceService,
  required AuthService authService,
  required FeedbackRepository feedbackRepository,
}) async {
  final ownerEmail = authService.currentUserEmail;
  if (ownerEmail == null || ownerEmail.isEmpty) {
    throw StateError('Device owner must be signed in to submit feedback.');
  }

  final savedMedia = <MediaItem>[];
  for (var i = 0; i < state.mediaItems.length; i++) {
    savedMedia.add(
      await mediaService.saveToPublicDownloads(state.mediaItems[i], index: i),
    );
  }
  final device = state.deviceModel.isNotEmpty
      ? state.deviceModel
      : await deviceService.getDeviceModel();
  final entry = FeedbackEntry(
    ownerEmail: ownerEmail,
    userName: state.userName.trim(),
    userEmail: state.userEmail.trim(),
    userContact: state.userContact.trim(),
    category: state.category?.trim(),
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
  return FeedbackSaveResult(id: id, savedMedia: savedMedia);
}
