import 'package:flutter/services.dart';

import '../../../core/utils/app_logger.dart';
import '../../../data/models/media_item.dart';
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
  } on PlatformException catch (error) {
    AppLogger.media(
      'picker platform error kind=${kind.name} code=${error.code}',
    );
    return state.copyWith(
      isPickingMedia: false,
      mediaPickError: mapMediaPickError(error),
    );
  } catch (_) {
    AppLogger.media('picker error kind=${kind.name}');
    return state.copyWith(
      isPickingMedia: false,
      mediaPickError:
          'Could not access media. Check permissions and try again.',
    );
  }
}

String mapMediaPickError(PlatformException error) {
  return switch (error.code) {
    'camera_access_denied' =>
      'Camera permission was denied. Enable Camera access in App Settings to take photos.',
    'photo_access_denied' =>
      'Photo library permission was denied. Enable media access in App Settings.',
    'already_active' => 'Media picker is already open.',
    _ =>
      error.message?.isNotEmpty == true
          ? error.message!
          : 'Could not access media. Check permissions and try again.',
  };
}

Future<List<MediaItem>> saveStagedMediaAttachments({
  required List<MediaItem> items,
  required MediaService mediaService,
  void Function(String label, double? progress)? onProgress,
}) async {
  final saved = <MediaItem>[];
  final total = items.length;
  for (var i = 0; i < total; i++) {
    onProgress?.call('Saving attachment ${i + 1} of $total...', i / total);
    saved.add(
      await mediaService.saveToPublicDownloads(
        items[i],
        index: i,
        onProgress: (filePct) {
          final pctText = (filePct * 100).round();
          onProgress?.call(
            'Saving attachment ${i + 1} of $total ($pctText%)...',
            (i + filePct) / total,
          );
        },
      ),
    );
  }
  onProgress?.call('Saving feedback entry...', null);
  return saved;
}
