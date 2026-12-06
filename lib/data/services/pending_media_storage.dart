import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/app_logger.dart';
import '../models/media_item.dart';

class PendingMediaStorage {
  PendingMediaStorage({
    Future<Directory> Function()? directoryProvider,
    DateTime Function()? nowProvider,
    this.maxFileBytes = 200 * 1024 * 1024,
  }) : _directoryProvider =
           directoryProvider ?? getApplicationDocumentsDirectory,
       _nowProvider = nowProvider ?? DateTime.now;

  static const String folderName = 'pending_media';
  final Future<Directory> Function() _directoryProvider;
  final DateTime Function() _nowProvider;
  final int maxFileBytes;
  int _counter = 0;

  Future<Directory?> _pendingDir({bool create = true}) async {
    try {
      final root = await _directoryProvider();
      final dir = Directory(p.join(root.path, folderName));
      if (create && !await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } catch (_) {
      return null;
    }
  }

  Future<String> copyToPending(String sourcePath, MediaType type) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw MediaFailure.copyFailed('Captured file no longer exists.');
    }
    final size = await source.length();
    if (size <= 0) {
      throw MediaFailure.copyFailed(
        'Captured file was empty. Please try again.',
      );
    }
    if (size > maxFileBytes) {
      throw MediaFailure.fileTooLarge(maxMb: maxFileBytes ~/ (1024 * 1024));
    }

    final dir = await _pendingDir(create: true);
    if (dir == null) {
      throw MediaFailure.copyFailed('App storage directory is unavailable.');
    }

    final ext = p.extension(sourcePath).toLowerCase();
    final safeExt = ext.isNotEmpty
        ? ext
        : (type == MediaType.image ? '.jpg' : '.mp4');
    final stamp = _nowProvider().millisecondsSinceEpoch;
    final destPath = p.join(dir.path, 'pending_${stamp}_${_counter++}$safeExt');
    final destFile = File(destPath);

    try {
      await source.openRead().pipe(destFile.openWrite());
      final copiedSize = await destFile.length();
      AppLogger.media('copied to app dir path=$destPath size=$copiedSize');
      return destPath;
    } catch (error) {
      if (await destFile.exists()) {
        try {
          await destFile.delete();
        } catch (_) {}
      }
      if (error is MediaFailure) rethrow;
      throw MediaFailure.copyFailed();
    }
  }

  bool isPendingPath(String uri) {
    final normalized = uri.replaceAll('\\', '/');
    return normalized.contains('/$folderName/');
  }

  Future<void> deleteFiles(
    Iterable<String> paths, {
    Set<String> protectedPaths = const {},
  }) async {
    for (final path in paths) {
      if (path.startsWith('content://') || protectedPaths.contains(path)) {
        continue;
      }
      if (!isPendingPath(path)) continue;
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }

  Future<void> clearAll({Set<String> protectedPaths = const {}}) async {
    final dir = await _pendingDir(create: false);
    if (dir == null || !await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      if (protectedPaths.contains(entity.path)) continue;
      try {
        await entity.delete();
      } catch (_) {}
    }
  }

  Future<int> cleanupOrphanFiles({
    Duration maxAge = const Duration(days: 7),
    Set<String> activeDraftPaths = const {},
  }) async {
    final dir = await _pendingDir(create: false);
    if (dir == null || !await dir.exists()) return 0;
    final cutoff = _nowProvider().subtract(maxAge);
    var deleted = 0;
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      if (activeDraftPaths.contains(entity.path)) continue;
      try {
        final stat = await entity.stat();
        if (stat.modified.isBefore(cutoff)) {
          await entity.delete();
          deleted++;
        }
      } catch (_) {}
    }
    return deleted;
  }
}
