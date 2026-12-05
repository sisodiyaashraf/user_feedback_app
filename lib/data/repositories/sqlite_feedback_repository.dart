import '../models/feedback_entry.dart';
import '../models/media_item.dart';
import '../services/database_service.dart';
import 'feedback_repository.dart';

class SqliteFeedbackRepository implements FeedbackRepository {
  const SqliteFeedbackRepository({required DatabaseService databaseService})
    : _databaseService = databaseService;

  final DatabaseService _databaseService;

  @override
  Future<int> insertFeedback(
    FeedbackEntry entry, {
    List<MediaItem> mediaItems = const [],
  }) {
    return _databaseService.insertFeedback(entry, mediaItems: mediaItems);
  }

  @override
  Future<FeedbackEntry?> getFeedbackById(int id) {
    return _databaseService.getFeedbackById(id);
  }

  @override
  Future<List<FeedbackEntry>> getAllFeedback(String ownerEmail) {
    return _databaseService.getAllFeedback(ownerEmail);
  }

  @override
  Future<int> countAll(String ownerEmail) {
    return _databaseService.countAll(ownerEmail);
  }

  @override
  Future<int> countToday(String ownerEmail, {DateTime? now}) {
    return _databaseService.countToday(ownerEmail, now: now);
  }
}
