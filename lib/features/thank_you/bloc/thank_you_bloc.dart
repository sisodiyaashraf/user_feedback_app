import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'thank_you_event.dart';
import 'thank_you_state.dart';

class ThankYouBloc extends Bloc<ThankYouEvent, ThankYouState> {
  ThankYouBloc({
    this.initialSeconds = 3,
    this.tickDuration = const Duration(seconds: 1),
  }) : super(ThankYouState(secondsRemaining: initialSeconds)) {
    on<ThankYouStarted>(_onStarted);
    on<ThankYouTicked>(_onTicked);
    on<ThankYouRedirectRequested>(_onRedirectRequested);
  }

  final int initialSeconds;
  final Duration tickDuration;
  Timer? _timer;

  void _onStarted(ThankYouStarted event, Emitter<ThankYouState> emit) {
    _timer?.cancel();
    var remaining = initialSeconds;
    emit(ThankYouState(secondsRemaining: remaining));

    _timer = Timer.periodic(tickDuration, (timer) {
      remaining -= 1;
      if (isClosed) {
        timer.cancel();
        return;
      }
      add(ThankYouTicked(remaining));
      if (remaining <= 0) {
        timer.cancel();
      }
    });
  }

  void _onTicked(ThankYouTicked event, Emitter<ThankYouState> emit) {
    final next = event.secondsRemaining.clamp(0, initialSeconds);
    emit(ThankYouState(
      secondsRemaining: next,
      shouldRedirect: next == 0,
    ));
  }

  void _onRedirectRequested(
    ThankYouRedirectRequested event,
    Emitter<ThankYouState> emit,
  ) {
    _timer?.cancel();
    emit(const ThankYouState(secondsRemaining: 0, shouldRedirect: true));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
