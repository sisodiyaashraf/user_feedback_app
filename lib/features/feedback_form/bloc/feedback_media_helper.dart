import 'package:flutter/services.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/app_logger.dart';
import '../../../data/models/media_item.dart';
import '../../../data/services/media_service.dart';
import 'feedback_form_event.dart';
import 'feedback_form_state.dart';
import 'feedback_submission_helper.dart';

Future<FeedbackFormState> pickAndStageMedia({
  required FeedbackFormState Function() readLatestState,
  required MediaService mediaService,
  required MediaPickKind kind,
}) async {
  try {
    final item = await pickMediaByKind(mediaService, kind);
    final latest = readLatestState();
    if (item == null) {
      AppLogger.media('picker canceled kind=${kind.name}');
      return latest.copyWith(isPickingMedia: false);
    }
    if (!latest.canAddMoreMedia) {
      return latest.copyWith(
        isPickingMedia: false,
        mediaPickError:
            'Maximum ${FeedbackFormState.maxMediaCount} attachments allowed.',
      );
    }
    final updated = [...latest.mediaItems, item];
    AppLogger.form('media added count=${updated.length}');
    return latest.copyWith(isPickingMedia: false, mediaItems: updated);
  } on MediaFailure catch (failure) {
    AppLogger.media('picker media failure code=${failure.code}');
    return readLatestState().copyWith(
      isPickingMedia: false,
      mediaPickError: failure.message,
    );
  } on PlatformException catch (error) {
    final failure = mapMediaPlatformFailure(error);
    AppLogger.media('picker platform error kind=${kind.name} code=${error.code}');
    return readLatestState().copyWith(
      isPickingMedia: false,
      mediaPickError: failure.message,
    );
  } catch (_) {
    final failure = MediaFailure.copyFailed();
    AppLogger.media('picker unexpected error kind=${kind.name}');
    return readLatestState().copyWith(
      isPickingMedia: false,
      mediaPickError: failure.message,
    );
  }
}

Future<FeedbackFormState> recoverLostMediaIntoState({
  required FeedbackFormState Function() readLatestState,
  required MediaService mediaService,
}) async {
  try {
    final recovered = await mediaService.retrieveLostMedia();
    if (recovered.isEmpty) return readLatestState();
    final latest = readLatestState();
    final remainingSlots = FeedbackFormState.maxMediaCount - latest.mediaItems.length;
    if (remainingSlots <= 0) return latest;
    final existingUris = latest.mediaItems.map((m) => m.uri).toSet();
    final toAdd = recovered
        .where((m) => !existingUris.contains(m.uri))
        .take(remainingSlots)
        .toList();
    if (toAdd.isEmpty) return latest;
    final updated = [...latest.mediaItems, ...toAdd];
    AppLogger.form('media added count=${updated.length}');
    return latest.copyWith(
      mediaItems: updated,
      recoveredMediaTick: latest.recoveredMediaTick + 1,
      recoveredMediaMessage: 'Restored your photo',
      clearMediaPickError: true,
    );
  } on MissingPluginException {
    return readLatestState();
  } on MediaFailure catch (failure) {
    return readLatestState().copyWith(mediaPickError: failure.message);
  } on PlatformException catch (error) {
    return readLatestState().copyWith(
      mediaPickError: mapMediaPlatformFailure(error).message,
    );
  } catch (_) {
    return readLatestState().copyWith(
      mediaPickError: MediaFailure.copyFailed().message,
    );
  }
}

MediaFailure mapMediaPlatformFailure(PlatformException error) {
  final code = error.code.toLowerCase();
  final msg = (error.message ?? '').toLowerCase();
  final isPerm = code.contains('permanently') || msg.contains('permanently');
  if (code == 'camera_access_denied') {
    return isPerm
        ? MediaFailure.permanentlyDenied(isCamera: true)
        : MediaFailure.permissionDenied(isCamera: true);
  }
  if (code == 'photo_access_denied') {
    return isPerm
        ? MediaFailure.permanentlyDenied(isCamera: false)
        : MediaFailure.permissionDenied(isCamera: false);
  }
  if (code == 'empty_capture') {
    return MediaFailure.copyFailed(
      error.message ?? 'Camera did not save a valid photo. Please try again.',
    );
  }
  if (code == 'already_active') {
    return const MediaFailure(
      'Media picker is already open.',
      kind: MediaFailureKind.unknown,
      code: 'already_active',
    );
  }
  return MediaFailure(
    error.message?.isNotEmpty == true
        ? error.message!
        : 'Could not access media. Check permissions and try again.',
    kind: MediaFailureKind.unknown,
    code: error.code,
  );
}

String mapMediaPickError(PlatformException error) =>
    mapMediaPlatformFailure(error).message;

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
