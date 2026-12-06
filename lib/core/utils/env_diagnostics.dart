import 'package:flutter/foundation.dart';

import '../../core/constants/db_constants.dart';
import '../../data/services/biometric_service.dart';
import '../../data/services/device_service.dart';
import '../../data/services/media_store_channel.dart';
import 'app_logger.dart';

Future<void> logDebugEnvironment({
  required MediaStoreChannel mediaStoreChannel,
  required DeviceService deviceService,
  required BiometricService biometricService,
}) async {
  if (!kDebugMode) return;
  try {
    final playStatus = await mediaStoreChannel.checkPlayServices();
    final model = await deviceService.getDeviceModel();
    final bioSupported = await biometricService.isDeviceSupported();
    AppLogger.env(
      'sdk=${playStatus.sdkInt} '
      'model=$model '
      'playServices=${playStatus.available ? 'yes' : 'no'}(${playStatus.statusName}) '
      'biometrics=${bioSupported ? 'yes' : 'no'} '
      'dbVersion=${DbConstants.databaseVersion} '
      'build=${playStatus.signedBuildType}',
    );
  } catch (error) {
    AppLogger.env('diagnostics skipped: $error');
  }
}
