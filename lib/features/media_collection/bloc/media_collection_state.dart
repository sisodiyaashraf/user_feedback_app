import 'package:equatable/equatable.dart';

final class MediaCollectionState extends Equatable {
  const MediaCollectionState({this.attachmentPaths = const []});

  final List<String> attachmentPaths;

  @override
  List<Object?> get props => [attachmentPaths];
}
