import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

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

  Future<MediaItem?> pickAndSaveImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    final file = await _picker.pickImage(source: source, imageQuality: 85);
    if (file == null) {
      return null;
    }
    return _savePickedFile(file, MediaType.image);
  }

  Future<MediaItem?> pickAndSaveVideo({
    ImageSource source = ImageSource.gallery,
  }) async {
    final file = await _picker.pickVideo(source: source);
    if (file == null) {
      return null;
    }
    return _savePickedFile(file, MediaType.video);
  }

  Future<MediaItem> _savePickedFile(XFile file, MediaType type) async {
    final ext = p.extension(file.path).toLowerCase();
    final fallbackExt = type == MediaType.image ? '.jpg' : '.mp4';
    final safeExt = ext.isNotEmpty ? ext : fallbackExt;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final prefix = type == MediaType.image ? 'IMG' : 'VID';
    final fileName = '${prefix}_$timestamp$safeExt';

    final saved = await _mediaStore.saveToDownloads(
      fileName: fileName,
      mimeType: _resolveMimeType(safeExt, type),
      sourcePath: file.path,
      subFolder: _mediaSubFolder,
    );

    final resolvedUri =
        saved.uri.isNotEmpty ? saved.uri : saved.displayPath;
    return MediaItem(uri: resolvedUri, type: type);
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
