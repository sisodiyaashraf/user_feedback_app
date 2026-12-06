import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/core/constants/db_constants.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/services/database_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('DatabaseService fresh install, v3 upgrade, and Unicode', () {
    test('creates fresh v3 database with display_path and foreign keys', () async {
      final tempDir = await Directory.systemTemp.createTemp('db_fresh_');
      final dbPath = p.join(tempDir.path, DbConstants.databaseName);
      final service = DatabaseService.forTesting(dbPath: dbPath);

      final db = await service.database;
      expect(await db.getVersion(), DbConstants.databaseVersion);

      final mediaCols = await db.rawQuery('PRAGMA table_info(media)');
      expect(mediaCols.any((c) => c['name'] == 'display_path'), isTrue);

      final id = await service.insertFeedback(
        FeedbackEntry(
          ownerEmail: 'owner@example.com',
          userName: 'अनीता शर्मा 🚀',
          userEmail: 'anita@example.com',
          userContact: '9876543210',
          category: 'UI Bug',
          bugTitle: 'बहुत लंबा शीर्षक और इमोजी 🐛',
          description: 'नमस्ते दुनिया! ' * 300,
          deviceModel: 'Realme RMX5110 (Android 16)',
          createdAt: DateTime(2026, 12, 6, 10, 0),
        ),
        mediaItems: const [
          MediaItem(
            uri: 'content://media/external/downloads/77',
            type: MediaType.image,
            displayPath: 'Download/UserFeedback/feedback_1700000_0.jpg',
          ),
        ],
      );

      final saved = await service.getFeedbackById(id);
      expect(saved, isNotNull);
      expect(saved!.userName, 'अनीता शर्मा 🚀');
      expect(saved.description.length, greaterThan(4000));
      expect(saved.mediaPaths, ['content://media/external/downloads/77']);
      expect(
        saved.mediaDisplayPaths,
        ['Download/UserFeedback/feedback_1700000_0.jpg'],
      );

      final all = await service.getAllFeedback('owner@example.com');
      expect(
        all.first.mediaDisplayPaths,
        ['Download/UserFeedback/feedback_1700000_0.jpg'],
      );

      await service.close();
      await tempDir.delete(recursive: true);
    });

    test('upgrades v1 database straight to v3 adding category and display_path', () async {
      final tempDir = await Directory.systemTemp.createTemp('db_v1_v3_');
      final dbPath = p.join(tempDir.path, 'v1.db');
      final v1 = await openDatabase(
        dbPath,
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE feedback (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              owner_email TEXT NOT NULL,
              user_name TEXT NOT NULL,
              user_email TEXT NOT NULL,
              user_contact TEXT NOT NULL,
              bug_title TEXT NOT NULL,
              description TEXT NOT NULL,
              device_model TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE media (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              feedback_id INTEGER NOT NULL,
              uri TEXT NOT NULL,
              type TEXT NOT NULL,
              FOREIGN KEY (feedback_id) REFERENCES feedback (id) ON DELETE CASCADE
            )
          ''');
        },
      );
      final oldId = await v1.insert('feedback', {
        'owner_email': 'legacy@example.com',
        'user_name': 'Old User',
        'user_email': 'old@example.com',
        'user_contact': '1234567',
        'bug_title': 'Legacy bug',
        'description': 'From v1',
        'device_model': 'Pixel 6',
        'created_at': DateTime(2026, 12, 1).toIso8601String(),
      });
      await v1.insert('media', {
        'feedback_id': oldId,
        'uri': 'content://media/external/downloads/1',
        'type': 'image',
      });
      await v1.close();

      final upgraded = DatabaseService.forTesting(dbPath: dbPath);
      final db = await upgraded.database;
      expect(await db.getVersion(), DbConstants.databaseVersion);

      final entries = await upgraded.getAllFeedback('legacy@example.com');
      expect(entries, hasLength(1));
      expect(entries.first.mediaPaths, ['content://media/external/downloads/1']);
      expect(entries.first.mediaDisplayPaths, ['content://media/external/downloads/1']);

      await upgraded.close();
      await tempDir.delete(recursive: true);
    });
  });
}
