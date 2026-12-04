import 'package:equatable/equatable.dart';

final class BugDescriptionState extends Equatable {
  const BugDescriptionState({this.title = '', this.description = ''});

  final String title;
  final String description;

  @override
  List<Object?> get props => [title, description];
}
