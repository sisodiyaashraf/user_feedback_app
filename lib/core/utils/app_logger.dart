import 'package:flutter/foundation.dart';

abstract final class AppLogger {
  static void auth(String message) => _log('AUTH', message);
  static void form(String message) => _log('FORM', message);
  static void db(String message) => _log('DB', message);
  static void media(String message) => _log('MEDIA', message);
  static void export(String message) => _log('EXPORT', message);
  static void bio(String message) => _log('BIO', message);
  static void nav(String message) => _log('NAV', message);
  static void env(String message) => _log('ENV', message);

  static void _log(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[$tag] $message');
    }
  }

  static String maskEmail(String? email) {
    if (email == null || email.trim().isEmpty) return '<none>';
    final trimmed = email.trim();
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 0) return '***';
    final domain = trimmed.substring(atIndex);
    return '${trimmed[0]}***$domain';
  }
}
