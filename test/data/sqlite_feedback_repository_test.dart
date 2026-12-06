import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/data/models/feedback_entry.dart';
import 'package:user_feedback_app/data/models/media_item.dart';
import 'package:user_feedback_app/data/repositories/sqlite_feedback_repository.dart';
import 'package:user_feedback_app/data/services/database_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('SqliteFeedbackRepository', () {
    late DatabaseService dbService;
    late SqliteFeedbackRepository repo;

    setUp(() {
      dbService = DatabaseService.forTesting(dbPath: inMemoryDatabasePath);
      repo = SqliteFeedbackRepository(databaseService: dbService);
    });

    tearDown(() async => dbService.close());

    test(
      'delegates insert, getById, owner-filtered list, countAll, and countToday',
      () async {
        final now = DateTime(2026, 12, 6, 10, 30);
        final id1 = await repo.insertFeedback(
          FeedbackEntry(
            ownerEmail: 'a@example.com',
            userName: 'Alice',
            userEmail: 'alice@test.com',
            userContact: '5551112222',
            category: 'Crash',
            bugTitle: 'Crash on boot',
            description: 'App closes immediately.',
            deviceModel: 'RMX5110',
            createdAt: now,
          ),
          mediaItems: const [
            MediaItem(uri: 'content://media/1', type: MediaType.image),
          ],
        );
        await repo.insertFeedback(
          FeedbackEntry(
            ownerEmail: 'b@example.com',
            userName: 'Bob',
            userEmail: 'bob@test.com',
            userContact: '5553334444',
            category: 'Other',
            bugTitle: 'Minor',
            description: 'Spacing issue on footer.',
            deviceModel: 'RMX5110',
            createdAt: now,
          ),
        );

        final fetched = await repo.getFeedbackById(id1);
        expect(fetched, isNotNull);
        expect(fetched!.mediaPaths, ['content://media/1']);

        expect(await repo.countAll('a@example.com'), 1);
        expect(await repo.countToday('a@example.com', now: now), 1);
        expect(
          (await repo.getAllFeedback('a@example.com')).single.userName,
          'Alice',
        );
        expect(
          (await repo.getAllFeedback('b@example.com')).single.userName,
          'Bob',
        );
      },
    );
  });
}
