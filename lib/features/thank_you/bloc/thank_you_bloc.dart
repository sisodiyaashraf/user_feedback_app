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
    on<ThankYouAppPaused>(_onPaused);
    on<ThankYouAppResumed>(_onResumed);
    on<ThankYouRedirectRequested>(_onRedirectRequested);
  }

  final int initialSeconds;
  final Duration tickDuration;
  Timer? _timer;
  DateTime? _targetEndTime;
  bool _redirectEmitted = false;

  void _onStarted(ThankYouStarted event, Emitter<ThankYouState> emit) {
    _timer?.cancel();
    _redirectEmitted = false;
    _targetEndTime = DateTime.now().add(tickDuration * initialSeconds);
    emit(ThankYouState(secondsRemaining: initialSeconds));
    _startTimer(initialSeconds);
  }

  void _startTimer(int startRemaining) {
    _timer?.cancel();
    var remaining = startRemaining;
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
    if (_redirectEmitted) return;
    final next = event.secondsRemaining.clamp(0, initialSeconds);
    if (next == 0) {
      _redirectEmitted = true;
      _timer?.cancel();
      emit(const ThankYouState(secondsRemaining: 0, shouldRedirect: true));
      return;
    }
    emit(ThankYouState(secondsRemaining: next));
  }

  void _onPaused(ThankYouAppPaused event, Emitter<ThankYouState> emit) {
    _timer?.cancel();
  }

  void _onResumed(ThankYouAppResumed event, Emitter<ThankYouState> emit) {
    if (_redirectEmitted || _targetEndTime == null) return;
    final remainingMs = _targetEndTime!
        .difference(DateTime.now())
        .inMilliseconds;
    if (remainingMs <= 0) {
      _redirectEmitted = true;
      _timer?.cancel();
      emit(const ThankYouState(secondsRemaining: 0, shouldRedirect: true));
      return;
    }
    final remainingTicks = (remainingMs / tickDuration.inMilliseconds)
        .ceil()
        .clamp(1, initialSeconds);
    emit(ThankYouState(secondsRemaining: remainingTicks));
    _startTimer(remainingTicks);
  }

  void _onRedirectRequested(
    ThankYouRedirectRequested event,
    Emitter<ThankYouState> emit,
  ) {
    if (_redirectEmitted) return;
    _redirectEmitted = true;
    _timer?.cancel();
    emit(const ThankYouState(secondsRemaining: 0, shouldRedirect: true));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
