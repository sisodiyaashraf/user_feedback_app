import 'package:equatable/equatable.dart';

final class ThankYouState extends Equatable {
  const ThankYouState({this.savedCount = 0});

  final int savedCount;

  @override
  List<Object?> get props => [savedCount];
}
