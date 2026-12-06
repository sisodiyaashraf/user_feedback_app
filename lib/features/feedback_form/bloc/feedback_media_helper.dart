import '../../../data/repositories/feedback_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/device_service.dart';
import '../../../data/services/media_service.dart';
import '../../../core/utils/app_logger.dart';
import 'feedback_form_event.dart';
import 'feedback_form_state.dart';
import 'feedback_submission_helper.dart';

Future<FeedbackFormState> loadInitialOrResetState({
  required FeedbackFormState current,
  required DeviceService deviceService,
  required AuthService authService,
  required FeedbackRepository feedbackRepository,
  required bool resetFields,
}) async {
  final model = current.deviceModel.isNotEmpty
      ? current.deviceModel
      : await deviceService.getDeviceModel();
  final count = await loadTodayCountForOwner(
    authService: authService,
    feedbackRepository: feedbackRepository,
  );
  if (resetFields) {
    AppLogger.form('FeedbackFormReset entriesToday=$count');
    return FeedbackFormState(
      deviceModel: model,
      entriesToday: count,
      attemptCount: current.attemptCount,
    );
  }
  return current.copyWith(deviceModel: model, entriesToday: count);
}

Future<FeedbackFormState> pickAndStageMedia({
  required FeedbackFormState state,
  required MediaService mediaService,
  required MediaPickKind kind,
}) async {
  try {
    final item = await pickMediaByKind(mediaService, kind);
    if (item == null) {
      AppLogger.media('picker canceled kind=${kind.name}');
      return state.copyWith(isPickingMedia: false);
    }
    final updated = [...state.mediaItems, item];
    AppLogger.media('staged kind=${kind.name} count=${updated.length}');
    return state.copyWith(isPickingMedia: false, mediaItems: updated);
  } catch (_) {
    AppLogger.media('picker error kind=${kind.name}');
    return state.copyWith(
      isPickingMedia: false,
      mediaPickError:
          'Could not access media. Check permissions and try again.',
    );
  }
}
