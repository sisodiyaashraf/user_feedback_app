import 'package:flutter/services.dart';

import '../../core/errors/app_failure.dart';

class SavedMediaStoreFile {
  const SavedMediaStoreFile({
    required this.uri,
    required this.displayPath,
  });

  final String uri;
  final String displayPath;
}

class PlayServicesStatus {
  const PlayServicesStatus({
    required this.available,
    required this.statusCode,
    required this.statusName,
    required this.sdkInt,
    this.signedBuildType = 'unknown',
  });

  final bool available;
  final int statusCode;
  final String statusName;
  final int sdkInt;
  final String signedBuildType;
}

class NativeCameraResult {
  const NativeCameraResult({
    this.path,
    this.canceled = false,
    this.unsupported = false,
  });
  final String? path;
  final bool canceled;
  final bool unsupported;
}

class MediaStoreChannel {
  static const MethodChannel _channel = MethodChannel(
    'com.example.user_feedback_app/media_store',
  );

  Future<PlayServicesStatus> checkPlayServices() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'checkPlayServices',
      );
      if (result == null) {
        return const PlayServicesStatus(
          available: true,
          statusCode: 0,
          statusName: 'SUCCESS',
          sdkInt: 0,
        );
      }
      return PlayServicesStatus(
        available: result['available'] as bool? ?? true,
        statusCode: result['statusCode'] as int? ?? 0,
        statusName: result['statusName'] as String? ?? 'UNKNOWN',
        sdkInt: result['sdkInt'] as int? ?? 0,
        signedBuildType: result['signedBuildType'] as String? ?? 'unknown',
      );
    } on MissingPluginException {
      return const PlayServicesStatus(
        available: true,
        statusCode: 0,
        statusName: 'UNAVAILABLE_IN_TEST',
        sdkInt: 0,
      );
    } on PlatformException {
      return const PlayServicesStatus(
        available: false,
        statusCode: -1,
        statusName: 'CHECK_FAILED',
        sdkInt: 0,
      );
    }
  }

  Future<SavedMediaStoreFile> saveToDownloads({
    required String fileName,
    required String mimeType,
    String? sourcePath,
    Uint8List? bytes,
    String subFolder = '',
    void Function(double progress)? onProgress,
  }) async {
    if (onProgress != null) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'saveProgress') {
          final args = call.arguments as Map<dynamic, dynamic>?;
          if (args != null && args['fileName'] == fileName) {
            final value = (args['progress'] as num?)?.toDouble();
            if (value != null) onProgress(value.clamp(0.0, 1.0));
          }
        }
      });
    }
    try {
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
        throw AppFailure(
          'MediaStore returned no result for $fileName',
          code: 'null_result',
        );
      }
      return SavedMediaStoreFile(
        uri: result['uri'] as String? ?? '',
        displayPath: result['displayPath'] as String? ?? '',
      );
    } on PlatformException catch (error) {
      throw mapMediaStoreFailure(error);
    } finally {
      if (onProgress != null) {
        _channel.setMethodCallHandler(null);
      }
    }
  }

  static AppFailure mapMediaStoreFailure(PlatformException error) {
    return switch (error.code) {
      'permission_denied' => const AppFailure(
        'Storage permission is required to save files into Downloads.',
        code: 'permission_denied',
      ),
      'insufficient_storage' => const AppFailure(
        'Not enough storage space to save file into Downloads.',
        code: 'insufficient_storage',
      ),
      'invalid_args' => const AppFailure(
        'Selected attachment is invalid or missing.',
        code: 'invalid_args',
      ),
      _ => AppFailure(
        error.message?.isNotEmpty == true
            ? error.message!
            : 'Unable to save file to Downloads.',
        code: error.code,
      ),
    };
  }

  Future<NativeCameraResult> captureCameraImage() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('captureCameraImage');
      if (result == null) return const NativeCameraResult(canceled: true);
      return NativeCameraResult(
        path: result['path'] as String?,
        canceled: result['canceled'] as bool? ?? false,
        unsupported: result['unsupported'] as bool? ?? false,
      );
    } on MissingPluginException {
      return const NativeCameraResult(unsupported: true);
    }
  }

  Future<String?> consumeLostCameraCapture() async {
    try {
      return await _channel.invokeMethod<String>('consumeLostCameraCapture');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
