import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

class DeviceService {
  DeviceService({DeviceInfoPlugin? deviceInfo})
    : _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _deviceInfo;

  Future<String> getDeviceModel() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return '${defaultTargetPlatform.name} Device';
    }
    final info = await _deviceInfo.androidInfo;
    final brand = _capitalize(info.brand.trim());
    final model = info.model.trim();
    final version = info.version.release.trim();
    return '$brand $model (Android $version)'.trim();
  }

  String _capitalize(String value) {
    if (value.isEmpty) {
      return value;
    }
    return value[0].toUpperCase() + value.substring(1);
  }
}
