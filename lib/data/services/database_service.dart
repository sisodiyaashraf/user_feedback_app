import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/db_constants.dart';
import '../../core/utils/app_logger.dart';
import '../models/feedback_entry.dart';
import '../models/media_item.dart';

class DatabaseService {
  DatabaseService._internal([this._customPath]);

  static final DatabaseService instance = DatabaseService._internal();
  factory DatabaseService() => instance;

  @visibleForTesting
  factory DatabaseService.forTesting({required String dbPath}) {
    return DatabaseService._internal(dbPath);
  }

  final String? _customPath;
  Database? _database;

  bool get isInitialized => _database != null;
  Future<Database> get database async => _database ??= await _openDatabase();

  Future<Database> _openDatabase() async {
    final path = _customPath ??
        p.join(await getDatabasesPath(), DbConstants.databaseName);
    return openDatabase(
      path,
      version: DbConstants.databaseVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(DbConstants.createFeedbackTableSql);
    await db.execute(DbConstants.createMediaTableSql);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      final cols = await db.rawQuery('PRAGMA table_info(${DbConstants.feedbackTable})');
      final hasCat = cols.any((c) => c['name'] == DbConstants.colCategory);
      if (!hasCat) {
        await db.execute(
          'ALTER TABLE ${DbConstants.feedbackTable} ADD COLUMN ${DbConstants.colCategory} TEXT',
        );
      }
      AppLogger.db('migrated schema v$oldVersion -> v$newVersion');
    }
  }

  Future<int> insertFeedback(
    FeedbackEntry entry, {
    List<MediaItem> mediaItems = const [],
  }) async {
    final db = await database;
    final id = await db.transaction((txn) async {
      final feedbackId = await txn.insert(DbConstants.feedbackTable, entry.toMap());
      final items = mediaItems.isNotEmpty
          ? mediaItems
          : entry.mediaPaths.map(_inferMediaItem).toList();
      for (final item in items) {
        await txn.insert(
          DbConstants.mediaTable,
          MediaItem(feedbackId: feedbackId, uri: item.uri, type: item.type).toMap(),
        );
      }
      return feedbackId;
    });
    AppLogger.db(
      'inserted feedbackId=$id media=${mediaItems.isNotEmpty ? mediaItems.length : entry.mediaPaths.length} '
      'owner=${AppLogger.maskEmail(entry.ownerEmail)}',
    );
    return id;
  }

  Future<FeedbackEntry?> getFeedbackById(int id) async {
    final db = await database;
    final rows = await db.query(
      DbConstants.feedbackTable,
      where: '${DbConstants.colId} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final media = await getMediaForFeedback(id);
    return FeedbackEntry.fromMap(
      rows.first,
      mediaPaths: media.map((m) => m.uri).toList(),
    );
  }

  Future<List<FeedbackEntry>> getAllFeedback(String ownerEmail) async {
    final db = await database;
    final rows = await db.query(
      DbConstants.feedbackTable,
      where: '${DbConstants.colOwnerEmail} = ?',
      whereArgs: [ownerEmail],
      orderBy: '${DbConstants.colCreatedAt} DESC, ${DbConstants.colId} DESC',
    );
    if (rows.isEmpty) return const [];
    final ids = rows.map((r) => r[DbConstants.colId]).whereType<int>().toList();
    final mediaMap = <int, List<String>>{};
    if (ids.isNotEmpty) {
      final placeholders = List.filled(ids.length, '?').join(',');
      final mediaRows = await db.query(
        DbConstants.mediaTable,
        where: '${DbConstants.colFeedbackId} IN ($placeholders)',
        whereArgs: ids,
        orderBy: '${DbConstants.colId} ASC',
      );
      for (final row in mediaRows) {
        final item = MediaItem.fromMap(row);
        if (item.feedbackId != null) {
          mediaMap.putIfAbsent(item.feedbackId!, () => []).add(item.uri);
        }
      }
    }
    return rows
        .map((r) => FeedbackEntry.fromMap(
              r,
              mediaPaths: mediaMap[r[DbConstants.colId]] ?? const [],
            ))
        .toList();
  }

  Future<List<MediaItem>> getMediaForFeedback(int feedbackId) async {
    final db = await database;
    final rows = await db.query(
      DbConstants.mediaTable,
      where: '${DbConstants.colFeedbackId} = ?',
      whereArgs: [feedbackId],
      orderBy: '${DbConstants.colId} ASC',
    );
    return rows.map(MediaItem.fromMap).toList();
  }

  Future<int> countAll(String ownerEmail) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM ${DbConstants.feedbackTable} WHERE ${DbConstants.colOwnerEmail} = ?',
      [ownerEmail],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> countToday(String ownerEmail, {DateTime? now}) async {
    final db = await database;
    final current = now ?? DateTime.now();
    final start = DateTime(current.year, current.month, current.day);
    final next = start.add(const Duration(days: 1));
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM ${DbConstants.feedbackTable} '
      'WHERE ${DbConstants.colOwnerEmail} = ? AND ${DbConstants.colCreatedAt} >= ? AND ${DbConstants.colCreatedAt} < ?',
      [ownerEmail, start.toIso8601String(), next.toIso8601String()],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  MediaItem _inferMediaItem(String path) {
    final lower = path.toLowerCase();
    const videoExts = ['.mp4', '.mov', '.avi', '.mkv', '.webm'];
    return MediaItem(
      uri: path,
      type: videoExts.any(lower.endsWith) ? MediaType.video : MediaType.image,
    );
  }
}
