import 'package:equatable/equatable.dart';

sealed class ThankYouEvent extends Equatable {
  const ThankYouEvent();

  @override
  List<Object?> get props => [];
}

final class ThankYouStarted extends ThankYouEvent {
  const ThankYouStarted();
}

final class ThankYouTicked extends ThankYouEvent {
  const ThankYouTicked(this.secondsRemaining);

  final int secondsRemaining;

  @override
  List<Object?> get props => [secondsRemaining];
}

final class ThankYouAppPaused extends ThankYouEvent {
  const ThankYouAppPaused();
}

final class ThankYouAppResumed extends ThankYouEvent {
  const ThankYouAppResumed();
}

final class ThankYouRedirectRequested extends ThankYouEvent {
  const ThankYouRedirectRequested();
}
