import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/repositories/sqlite_feedback_repository.dart';
import 'package:user_feedback_app/data/services/database_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('DatabaseService', () {
    late DatabaseService dbService;
    late SqliteFeedbackRepository repository;

    setUp(() {
      dbService = DatabaseService.forTesting(dbPath: inMemoryDatabasePath);
      repository = SqliteFeedbackRepository(databaseService: dbService);
    });

    tearDown(() async {
      await dbService.close();
    });

    test('inserts with media and cascades deletes via foreign key', () async {
      final entry = FeedbackEntry(
        ownerEmail: 'ownerA@example.com',
        userName: 'John Smith',
        userEmail: 'john@example.com',
        userContact: '555-9876',
        category: 'Performance',
        bugTitle: 'Video playback stutter',
        description: 'Drops frames after 5 seconds.',
        deviceModel: 'Samsung S23 (Android 14)',
        createdAt: DateTime(2026, 12, 5, 10, 0),
      );

      final feedbackId = await repository.insertFeedback(
        entry,
        mediaItems: const [
          MediaItem(uri: 'content://media/1', type: MediaType.image),
          MediaItem(uri: 'content://media/2', type: MediaType.video),
        ],
      );

      expect(await dbService.getMediaForFeedback(feedbackId), hasLength(2));

      final db = await dbService.database;
      await db.delete('feedback', where: 'id = ?', whereArgs: [feedbackId]);

      expect(await dbService.getMediaForFeedback(feedbackId), isEmpty);
      expect(await repository.countAll('ownerA@example.com'), 0);
    });

    test('isolates rows and counts by owner email', () async {
      final now = DateTime(2026, 12, 5, 11, 0);
      await repository.insertFeedback(
        FeedbackEntry(
          ownerEmail: 'ownerA@example.com',
          userName: 'Alice',
          userEmail: 'alice@example.com',
          userContact: '111',
          bugTitle: 'Owner A bug',
          description: 'Belongs to A',
          deviceModel: 'Pixel 8 (Android 14)',
          createdAt: now,
        ),
      );
      await repository.insertFeedback(
        FeedbackEntry(
          ownerEmail: 'ownerB@example.com',
          userName: 'Bob',
          userEmail: 'bob@example.com',
          userContact: '222',
          bugTitle: 'Owner B bug',
          description: 'Belongs to B',
          deviceModel: 'Pixel 8 (Android 14)',
          createdAt: now,
        ),
      );

      final entriesA = await repository.getAllFeedback('ownerA@example.com');
      final entriesB = await repository.getAllFeedback('ownerB@example.com');

      expect(entriesA.map((e) => e.bugTitle), ['Owner A bug']);
      expect(entriesB.map((e) => e.bugTitle), ['Owner B bug']);
      expect(await repository.countAll('ownerA@example.com'), 1);
      expect(await repository.countAll('ownerB@example.com'), 1);
      expect(await repository.countAll('ownerC@example.com'), 0);
    });

    test('countToday counts only current day rows for that owner', () async {
      final today = DateTime(2026, 12, 5, 10, 30);
      final yesterday = DateTime(2026, 12, 4, 23, 59);

      await repository.insertFeedback(
        FeedbackEntry(
          ownerEmail: 'ownerA@example.com',
          userName: 'Today User',
          userEmail: 't@example.com',
          userContact: '111',
          bugTitle: 'Today bug',
          description: 'Created today',
          deviceModel: 'Pixel 8 (Android 14)',
          createdAt: today,
        ),
      );
      await repository.insertFeedback(
        FeedbackEntry(
          ownerEmail: 'ownerA@example.com',
          userName: 'Yesterday User',
          userEmail: 'y@example.com',
          userContact: '222',
          bugTitle: 'Yesterday bug',
          description: 'Created yesterday',
          deviceModel: 'Pixel 8 (Android 14)',
          createdAt: yesterday,
        ),
      );
      await repository.insertFeedback(
        FeedbackEntry(
          ownerEmail: 'ownerB@example.com',
          userName: 'Other Owner',
          userEmail: 'o@example.com',
          userContact: '333',
          bugTitle: 'Other bug',
          description: 'Other owner today',
          deviceModel: 'Pixel 8 (Android 14)',
          createdAt: today,
        ),
      );

      expect(await repository.countToday('ownerA@example.com', now: today), 1);
      expect(await repository.countToday('ownerB@example.com', now: today), 1);
    });

    test('rolls back feedback insert if transaction fails on media', () async {
      final db = await dbService.database;
      await expectLater(
        () => db.transaction((txn) async {
          await txn.insert('feedback', {
            'owner_email': 'ownerA@example.com',
            'user_name': 'Jane',
            'user_email': 'jane@example.com',
            'user_contact': '555',
            'bug_title': 'Rollback test',
            'description': 'Should not persist',
            'device_model': 'Pixel 8 (Android 14)',
            'created_at': DateTime.now().toIso8601String(),
          });
          // Violate FK constraint inside the same transaction.
          await txn.insert('media', {
            'feedback_id': 999999,
            'uri': 'content://media/invalid',
            'type': 'image',
          });
        }),
        throwsA(isA<DatabaseException>()),
      );

      expect(await repository.countAll('ownerA@example.com'), 0);
    });

    test('upgrades v1 database to v2 preserving existing rows', () async {
      final tempDir = await Directory.systemTemp.createTemp('db_mig_test_');
      final dbPath = p.join(tempDir.path, 'legacy.db');

      final v1Db = await openDatabase(
        dbPath,
        version: 1,
        onCreate: (db, version) async {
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
      await v1Db.insert('feedback', {
        'owner_email': 'legacy@example.com',
        'user_name': 'Legacy User',
        'user_email': 'legacy@user.com',
        'user_contact': '5550000',
        'bug_title': 'Old report',
        'description': 'Stored in v1 schema',
        'device_model': 'Pixel 6 (Android 13)',
        'created_at': DateTime(2026, 12, 1, 9, 0).toIso8601String(),
      });
      await v1Db.close();

      final upgradedService = DatabaseService.forTesting(dbPath: dbPath);
      final entries = await upgradedService.getAllFeedback(
        'legacy@example.com',
      );
      expect(entries, hasLength(1));
      expect(entries.first.bugTitle, 'Old report');
      expect(entries.first.category, isNull);

      await upgradedService.insertFeedback(
        FeedbackEntry(
          ownerEmail: 'legacy@example.com',
          userName: 'V2 User',
          userEmail: 'v2@user.com',
          userContact: '5551111',
          category: 'Crash',
          bugTitle: 'New v2 report',
          description: 'Includes category column',
          deviceModel: 'Pixel 8 (Android 14)',
          createdAt: DateTime(2026, 12, 5, 10, 0),
        ),
      );
      final updatedEntries = await upgradedService.getAllFeedback(
        'legacy@example.com',
      );
      expect(updatedEntries, hasLength(2));
      expect(updatedEntries.first.category, 'Crash');

      await upgradedService.close();
      await tempDir.delete(recursive: true);
    });
  });
}
