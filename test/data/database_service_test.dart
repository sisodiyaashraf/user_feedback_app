import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/services/database_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('DatabaseService', () {
    late DatabaseService dbService;

    setUp(() {
      dbService = DatabaseService.forTesting(dbPath: inMemoryDatabasePath);
    });

    tearDown(() async {
      await dbService.close();
    });

    test('starts empty and increments count on insert', () async {
      expect(await dbService.getCount(), 0);

      final entry = FeedbackEntry(
        ownerEmail: 'owner@example.com',
        userName: 'Jane Doe',
        userEmail: 'jane@example.com',
        userContact: '555-1234',
        bugTitle: 'Keyboard covers submit button',
        description: 'Cannot tap submit when keyboard is open.',
        deviceModel: 'Google Pixel 7 (Android 14)',
        createdAt: DateTime(2026, 12, 4, 18, 0, 0),
      );

      final id = await dbService.insertFeedback(entry);

      expect(id, greaterThan(0));
      expect(await dbService.getCount(), 1);
    });

    test('stores and retrieves media items linked by foreign key', () async {
      final entry = FeedbackEntry(
        ownerEmail: 'owner@example.com',
        userName: 'John Smith',
        userEmail: 'john@example.com',
        userContact: '555-9876',
        bugTitle: 'Video playback stutter',
        description: 'Drops frames after 5 seconds.',
        deviceModel: 'Samsung S23 (Android 14)',
        createdAt: DateTime(2026, 12, 4, 19, 0, 0),
      );

      final mediaItems = [
        const MediaItem(
          uri: 'content://media/external/downloads/1',
          type: MediaType.image,
        ),
        const MediaItem(
          uri: 'content://media/external/downloads/2',
          type: MediaType.video,
        ),
      ];

      final feedbackId = await dbService.insertFeedback(
        entry,
        mediaItems: mediaItems,
      );

      final storedMedia = await dbService.getMediaForFeedback(feedbackId);
      expect(storedMedia, hasLength(2));
      expect(storedMedia[0].feedbackId, feedbackId);
      expect(storedMedia[0].type, MediaType.image);
      expect(storedMedia[1].type, MediaType.video);

      final allEntries = await dbService.getAllFeedback();
      expect(allEntries, hasLength(1));
      expect(allEntries.first.id, feedbackId);
      expect(allEntries.first.mediaPaths, [
        'content://media/external/downloads/1',
        'content://media/external/downloads/2',
      ]);
    });

    test('returns entries ordered newest first', () async {
      final older = FeedbackEntry(
        ownerEmail: 'owner@example.com',
        userName: 'First User',
        userEmail: 'first@example.com',
        userContact: '111',
        bugTitle: 'Older bug',
        description: 'First report',
        deviceModel: 'Pixel 6 (Android 13)',
        createdAt: DateTime(2026, 12, 4, 10, 0, 0),
      );
      final newer = FeedbackEntry(
        ownerEmail: 'owner@example.com',
        userName: 'Second User',
        userEmail: 'second@example.com',
        userContact: '222',
        bugTitle: 'Newer bug',
        description: 'Second report',
        deviceModel: 'Pixel 8 (Android 14)',
        createdAt: DateTime(2026, 12, 4, 12, 0, 0),
      );

      await dbService.insertFeedback(older);
      await dbService.insertFeedback(newer);

      final all = await dbService.getAllFeedback();
      expect(all, hasLength(2));
      expect(all.first.bugTitle, 'Newer bug');
      expect(all.last.bugTitle, 'Older bug');
    });
  });
}
