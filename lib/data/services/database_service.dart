import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/db_constants.dart';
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
      final columns = await db.rawQuery(
        'PRAGMA table_info(${DbConstants.feedbackTable})',
      );
      final hasCategory = columns.any(
        (col) => col['name'] == DbConstants.colCategory,
      );
      if (!hasCategory) {
        await db.execute(
          'ALTER TABLE ${DbConstants.feedbackTable} '
          'ADD COLUMN ${DbConstants.colCategory} TEXT',
        );
      }
    }
  }

  Future<int> insertFeedback(
    FeedbackEntry entry, {
    List<MediaItem> mediaItems = const [],
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      final feedbackId = await txn.insert(
        DbConstants.feedbackTable,
        entry.toMap(),
      );
      final items = mediaItems.isNotEmpty
          ? mediaItems
          : entry.mediaPaths.map(_inferMediaItem).toList();
      for (final item in items) {
        await txn.insert(
          DbConstants.mediaTable,
          MediaItem(
            feedbackId: feedbackId,
            uri: item.uri,
            type: item.type,
          ).toMap(),
        );
      }
      return feedbackId;
    });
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

    final mediaByFeedback = <int, List<String>>{};
    final feedbackIds = rows.map((r) => r[DbConstants.colId]).whereType<int>().toList();
    if (feedbackIds.isNotEmpty) {
      final placeholders = List.filled(feedbackIds.length, '?').join(',');
      final mediaRows = await db.query(
        DbConstants.mediaTable,
        where: '${DbConstants.colFeedbackId} IN ($placeholders)',
        whereArgs: feedbackIds,
        orderBy: '${DbConstants.colId} ASC',
      );
      for (final row in mediaRows) {
        final item = MediaItem.fromMap(row);
        final fid = item.feedbackId;
        if (fid != null) {
          mediaByFeedback.putIfAbsent(fid, () => []).add(item.uri);
        }
      }
    }

    return rows.map((row) {
      final id = row[DbConstants.colId] as int?;
      return FeedbackEntry.fromMap(
        row,
        mediaPaths: id != null ? (mediaByFeedback[id] ?? const []) : const [],
      );
    }).toList();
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
      'SELECT COUNT(*) FROM ${DbConstants.feedbackTable} '
      'WHERE ${DbConstants.colOwnerEmail} = ?',
      [ownerEmail],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> countToday(String ownerEmail, {DateTime? now}) async {
    final db = await database;
    final current = now ?? DateTime.now();
    final startOfDay = DateTime(current.year, current.month, current.day);
    final nextDay = startOfDay.add(const Duration(days: 1));
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM ${DbConstants.feedbackTable} '
      'WHERE ${DbConstants.colOwnerEmail} = ? '
      'AND ${DbConstants.colCreatedAt} >= ? '
      'AND ${DbConstants.colCreatedAt} < ?',
      [ownerEmail, startOfDay.toIso8601String(), nextDay.toIso8601String()],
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
    final isVideo = videoExts.any(lower.endsWith);
    return MediaItem(uri: path, type: isVideo ? MediaType.video : MediaType.image);
  }
}
