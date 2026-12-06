import 'package:sqflite/sqflite.dart';

import '../../core/constants/db_constants.dart';
import '../../core/utils/app_logger.dart';
import '../models/media_item.dart';

Future<void> upgradeFeedbackDatabase(
  Database db,
  int oldVersion,
  int newVersion,
) async {
  if (oldVersion < 2) {
    final cols = await db.rawQuery(
      'PRAGMA table_info(${DbConstants.feedbackTable})',
    );
    final hasCat = cols.any((c) => c['name'] == DbConstants.colCategory);
    if (!hasCat) {
      await db.execute(
        'ALTER TABLE ${DbConstants.feedbackTable} '
        'ADD COLUMN ${DbConstants.colCategory} TEXT',
      );
    }
  }
  if (oldVersion < 3) {
    final mediaCols = await db.rawQuery(
      'PRAGMA table_info(${DbConstants.mediaTable})',
    );
    final hasDisplay = mediaCols.any(
      (c) => c['name'] == DbConstants.colDisplayPath,
    );
    if (!hasDisplay) {
      await db.execute(
        'ALTER TABLE ${DbConstants.mediaTable} '
        'ADD COLUMN ${DbConstants.colDisplayPath} TEXT',
      );
    }
  }
  AppLogger.db('migrated schema v$oldVersion -> v$newVersion');
}

MediaItem inferMediaItemFromPath(String path) {
  final lower = path.toLowerCase();
  const videoExts = ['.mp4', '.mov', '.avi', '.mkv', '.webm'];
  return MediaItem(
    uri: path,
    type: videoExts.any(lower.endsWith) ? MediaType.video : MediaType.image,
  );
}
