import 'package:equatable/equatable.dart';

sealed class MediaCollectionEvent extends Equatable {
  const MediaCollectionEvent();

  @override
  List<Object?> get props => [];
}

final class MediaCollectionReset extends MediaCollectionEvent {
  const MediaCollectionReset();
}
