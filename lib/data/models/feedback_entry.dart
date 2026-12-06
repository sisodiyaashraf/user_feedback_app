import 'package:equatable/equatable.dart';

class FeedbackEntry extends Equatable {
  const FeedbackEntry({
    this.id,
    required this.ownerEmail,
    required this.userName,
    required this.userEmail,
    required this.userContact,
    this.category,
    required this.bugTitle,
    required this.description,
    required this.deviceModel,
    this.mediaPaths = const [],
    this.mediaDisplayPaths = const [],
    required this.createdAt,
  });

  final int? id;
  final String ownerEmail;
  final String userName;
  final String userEmail;
  final String userContact;
  final String? category;
  final String bugTitle;
  final String description;
  final String deviceModel;
  final List<String> mediaPaths;
  final List<String> mediaDisplayPaths;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'owner_email': ownerEmail,
    'user_name': userName,
    'user_email': userEmail,
    'user_contact': userContact,
    'category': category,
    'bug_title': bugTitle,
    'description': description,
    'device_model': deviceModel,
    'created_at': createdAt.toIso8601String(),
  };

  factory FeedbackEntry.fromMap(
    Map<String, Object?> map, {
    List<String> mediaPaths = const [],
    List<String> mediaDisplayPaths = const [],
  }) {
    return FeedbackEntry(
      id: map['id'] as int?,
      ownerEmail: map['owner_email'] as String? ?? '',
      userName: map['user_name'] as String? ?? '',
      userEmail: map['user_email'] as String? ?? '',
      userContact: map['user_contact'] as String? ?? '',
      category: map['category'] as String?,
      bugTitle: map['bug_title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      deviceModel: map['device_model'] as String? ?? '',
      mediaPaths: List<String>.unmodifiable(mediaPaths),
      mediaDisplayPaths: List<String>.unmodifiable(mediaDisplayPaths),
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  FeedbackEntry copyWith({
    int? id,
    String? ownerEmail,
    String? userName,
    String? userEmail,
    String? userContact,
    String? category,
    String? bugTitle,
    String? description,
    String? deviceModel,
    List<String>? mediaPaths,
    List<String>? mediaDisplayPaths,
    DateTime? createdAt,
  }) {
    return FeedbackEntry(
      id: id ?? this.id,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userContact: userContact ?? this.userContact,
      category: category ?? this.category,
      bugTitle: bugTitle ?? this.bugTitle,
      description: description ?? this.description,
      deviceModel: deviceModel ?? this.deviceModel,
      mediaPaths: mediaPaths ?? this.mediaPaths,
      mediaDisplayPaths: mediaDisplayPaths ?? this.mediaDisplayPaths,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    ownerEmail,
    userName,
    userEmail,
    userContact,
    category,
    bugTitle,
    description,
    deviceModel,
    mediaPaths,
    mediaDisplayPaths,
    createdAt,
  ];
}
