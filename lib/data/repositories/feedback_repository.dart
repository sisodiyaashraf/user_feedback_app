import '../models/feedback_entry.dart';
import '../models/media_item.dart';

abstract class FeedbackRepository {
  Future<int> insertFeedback(
    FeedbackEntry entry, {
    List<MediaItem> mediaItems = const [],
  });

  Future<FeedbackEntry?> getFeedbackById(int id);

  Future<List<FeedbackEntry>> getAllFeedback(String ownerEmail);

  Future<int> countAll(String ownerEmail);

  Future<int> countToday(String ownerEmail, {DateTime? now});
}
