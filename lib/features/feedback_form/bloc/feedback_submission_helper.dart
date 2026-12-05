import 'package:image_picker/image_picker.dart';

import '../../../data/models/feedback_entry.dart';
import '../../../data/models/media_item.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/device_service.dart';
import '../../../data/services/media_service.dart';
import 'feedback_form_event.dart';
import 'feedback_form_state.dart';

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
