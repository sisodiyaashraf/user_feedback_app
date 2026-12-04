import 'package:equatable/equatable.dart';

enum MediaType {
  image,
  video;

  static MediaType fromString(String value) {
    return MediaType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => MediaType.image,
    );
  }
}

class MediaItem extends Equatable {
  const MediaItem({
    this.id,
    this.feedbackId,
    required this.uri,
    required this.type,
  });

  final int? id;
  final int? feedbackId;
  final String uri;
  final MediaType type;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    if (feedbackId != null) 'feedback_id': feedbackId,
    'uri': uri,
    'type': type.name,
  };

  factory MediaItem.fromMap(Map<String, Object?> map) => MediaItem(
    id: map['id'] as int?,
    feedbackId: map['feedback_id'] as int?,
    uri: map['uri'] as String? ?? '',
    type: MediaType.fromString(map['type'] as String? ?? 'image'),
  );

  @override
  List<Object?> get props => [id, feedbackId, uri, type];
}
