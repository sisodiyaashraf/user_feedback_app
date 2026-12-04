import 'package:equatable/equatable.dart';

final class ThankYouState extends Equatable {
  const ThankYouState({
    this.secondsRemaining = 3,
    this.shouldRedirect = false,
  });

  final int secondsRemaining;
  final bool shouldRedirect;

  @override
  List<Object?> get props => [secondsRemaining, shouldRedirect];
}
