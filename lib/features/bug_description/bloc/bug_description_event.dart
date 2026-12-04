import 'package:equatable/equatable.dart';

sealed class BugDescriptionEvent extends Equatable {
  const BugDescriptionEvent();

  @override
  List<Object?> get props => [];
}

final class BugDescriptionReset extends BugDescriptionEvent {
  const BugDescriptionReset();
}
