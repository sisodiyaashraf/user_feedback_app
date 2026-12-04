import 'package:flutter/services.dart';

class SavedMediaStoreFile {
  const SavedMediaStoreFile({
    required this.uri,
    required this.displayPath,
  });

  final String uri;
  final String displayPath;
}

class MediaStoreChannel {
  static const MethodChannel _channel = MethodChannel(
    'com.example.user_feedback_app/media_store',
  );

  Future<SavedMediaStoreFile> saveToDownloads({
    required String fileName,
    required String mimeType,
    String? sourcePath,
    Uint8List? bytes,
    String subFolder = '',
  }) async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'saveToDownloads',
      {
        'fileName': fileName,
        'mimeType': mimeType,
        'sourcePath': sourcePath,
        'bytes': bytes,
        'subFolder': subFolder,
      },
    );
    if (result == null) {
      throw PlatformException(
        code: 'null_result',
        message: 'MediaStore returned no result for $fileName',
      );
    }
    return SavedMediaStoreFile(
      uri: result['uri'] as String? ?? '',
      displayPath: result['displayPath'] as String? ?? '',
    );
  }
}
