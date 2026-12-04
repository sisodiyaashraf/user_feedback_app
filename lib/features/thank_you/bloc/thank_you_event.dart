import 'package:equatable/equatable.dart';

sealed class ThankYouEvent extends Equatable {
  const ThankYouEvent();

  @override
  List<Object?> get props => [];
}

final class ThankYouLoaded extends ThankYouEvent {
  const ThankYouLoaded();
}
