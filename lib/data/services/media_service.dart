import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../../core/utils/app_logger.dart';
import '../models/media_item.dart';
import 'media_store_channel.dart';
import 'pending_media_storage.dart';

class MediaService {
  MediaService({
    ImagePicker? picker,
    MediaStoreChannel? mediaStoreChannel,
    PendingMediaStorage? pendingStorage,
    bool? useNativeCamera,
  }) : _picker = picker ?? ImagePicker(),
       _mediaStore = mediaStoreChannel ?? MediaStoreChannel(),
       _pendingStorage = pendingStorage ?? PendingMediaStorage(),
       _useNativeCamera = useNativeCamera ?? (picker == null);

  static const String _mediaSubFolder = 'UserFeedback';
  static const double maxImageDimension = 1920;
  static const int defaultImageQuality = 85;

  final ImagePicker _picker;
  final MediaStoreChannel _mediaStore;
  final PendingMediaStorage _pendingStorage;
  final bool _useNativeCamera;

  Future<MediaItem?> pickImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    final kindName = source == ImageSource.camera
        ? 'cameraImage'
        : 'galleryImage';
    AppLogger.media('picking started kind=$kindName');
    if (source == ImageSource.camera &&
        _useNativeCamera &&
        defaultTargetPlatform == TargetPlatform.android) {
      final native = await _mediaStore.captureCameraImage();
      if (!native.unsupported) {
        if (native.canceled || native.path == null) {
          AppLogger.media('picker returned null');
          return null;
        }
        return _stagePickedFile(native.path!, MediaType.image);
      }
    }
    final file = await _picker.pickImage(
      source: source,
      maxWidth: maxImageDimension,
      maxHeight: maxImageDimension,
      imageQuality: defaultImageQuality,
    );
    if (file == null) {
      AppLogger.media('picker returned null');
      return null;
    }
    return _stagePickedFile(file.path, MediaType.image);
  }

  Future<MediaItem?> pickVideo({
    ImageSource source = ImageSource.gallery,
  }) async {
    AppLogger.media('picking started kind=galleryVideo');
    final file = await _picker.pickVideo(source: source);
    if (file == null) {
      AppLogger.media('picker returned null');
      return null;
    }
    return _stagePickedFile(file.path, MediaType.video);
  }

  Future<List<MediaItem>> retrieveLostMedia() async {
    if (defaultTargetPlatform != TargetPlatform.android) return const [];
    final items = <MediaItem>[];
    final lostNativePath = await _mediaStore.consumeLostCameraCapture();
    if (lostNativePath != null && await _isNonEmptyFile(lostNativePath)) {
      AppLogger.media('lost native camera recovered');
      items.add(await _stagePickedFile(lostNativePath, MediaType.image));
    }
    final response = await _picker.retrieveLostData();
    if (response.isEmpty) return items;
    if (response.exception != null) {
      if (items.isNotEmpty) return items;
      throw response.exception!;
    }
    final files = response.files ??
        (response.file != null ? [response.file!] : const <XFile>[]);
    if (files.isEmpty) return items;
    AppLogger.media('lost data recovered count=${files.length}');
    final isVideo = response.type == RetrieveType.video;
    for (final file in files) {
      if (!await _isNonEmptyFile(file.path)) {
        AppLogger.media('lost data skipped empty path=${file.path}');
        continue;
      }
      items.add(
        await _stagePickedFile(
          file.path,
          isVideo ? MediaType.video : MediaType.image,
        ),
      );
    }
    return items;
  }

  Future<bool> _isNonEmptyFile(String path) async {
    final file = File(path);
    return await file.exists() && await file.length() > 0;
  }

  Future<MediaItem> _stagePickedFile(String sourcePath, MediaType type) async {
    final sourceFile = File(sourcePath);
    final size = await sourceFile.exists() ? await sourceFile.length() : -1;
    AppLogger.media('picker returned path=$sourcePath size=$size');
    final pendingPath = await _pendingStorage.copyToPending(sourcePath, type);
    return MediaItem(uri: pendingPath, type: type);
  }

  Future<MediaItem> saveToPublicDownloads(
    MediaItem item, {
    int index = 0,
    void Function(double progress)? onProgress,
  }) async {
    if (item.uri.startsWith('content://')) return item;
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
      onProgress: onProgress,
    );

    final fallbackDisplay = '$_mediaSubFolder/$fileName';
    final displayPath = saved.displayPath.isNotEmpty
        ? saved.displayPath
        : 'Download/$fallbackDisplay';
    final resolvedUri = saved.uri.isNotEmpty ? saved.uri : displayPath;
    AppLogger.media('saved uri=$resolvedUri path=$displayPath');
    return MediaItem(
      uri: resolvedUri,
      type: item.type,
      displayPath: displayPath,
    );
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
