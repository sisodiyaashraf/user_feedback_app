import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../../core/utils/app_logger.dart';
import '../models/media_item.dart';
import 'media_store_channel.dart';

class MediaService {
  MediaService({
    ImagePicker? picker,
    MediaStoreChannel? mediaStoreChannel,
  }) : _picker = picker ?? ImagePicker(),
       _mediaStore = mediaStoreChannel ?? MediaStoreChannel();

  static const String _mediaSubFolder = 'UserFeedback';

  final ImagePicker _picker;
  final MediaStoreChannel _mediaStore;

  Future<MediaItem?> pickImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    final file = await _picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return null;
    return MediaItem(uri: file.path, type: MediaType.image);
  }

  Future<MediaItem?> pickVideo({
    ImageSource source = ImageSource.gallery,
  }) async {
    final file = await _picker.pickVideo(source: source);
    if (file == null) return null;
    return MediaItem(uri: file.path, type: MediaType.video);
  }

  Future<MediaItem> saveToPublicDownloads(
    MediaItem item, {
    int index = 0,
  }) async {
    if (item.uri.startsWith('content://')) {
      return item;
    }
    final ext = p.extension(item.uri).toLowerCase();
    final fallbackExt = item.type == MediaType.image ? '.jpg' : '.mp4';
    final safeExt = ext.isNotEmpty ? ext : fallbackExt;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'feedback_${timestamp}_$index$safeExt';

    final saved = await _mediaStore.saveToDownloads(
      fileName: fileName,
      mimeType: _resolveMimeType(safeExt, item.type),
      sourcePath: item.uri,
      subFolder: _mediaSubFolder,
    );

    final resolvedUri = saved.uri.isNotEmpty ? saved.uri : saved.displayPath;
    AppLogger.media('saved uri=$resolvedUri name=$fileName');
    return MediaItem(uri: resolvedUri, type: item.type);
  }

  String _resolveMimeType(String extension, MediaType type) {
    return switch (extension) {
      '.png' => 'image/png',
      '.webp' => 'image/webp',
      '.gif' => 'image/gif',
      '.heic' => 'image/heic',
      '.mov' => 'video/quicktime',
      '.mkv' => 'video/x-matroska',
      '.webm' => 'video/webm',
      '.avi' => 'video/x-msvideo',
      _ => type == MediaType.image ? 'image/jpeg' : 'video/mp4',
    };
  }
}
