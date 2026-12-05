import '../../../core/utils/app_logger.dart';
import '../../../data/services/media_service.dart';
import 'feedback_form_event.dart';
import 'feedback_form_state.dart';
import 'feedback_submission_helper.dart';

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
      mediaPickError: 'Could not access media. Check permissions and try again.',
    );
  }
}
