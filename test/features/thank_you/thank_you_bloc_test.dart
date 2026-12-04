import 'package:flutter_test/flutter_test.dart';
import 'package:user_feedback_app/features/thank_you/bloc/thank_you_bloc.dart';
import 'package:user_feedback_app/features/thank_you/bloc/thank_you_event.dart';

void main() {
  group('ThankYouBloc', () {
    test('counts down and triggers redirect after 3 ticks', () async {
      final bloc = ThankYouBloc(
        initialSeconds: 3,
        tickDuration: const Duration(milliseconds: 20),
      );

      bloc.add(const ThankYouStarted());
      expect(bloc.state.secondsRemaining, 3);
      expect(bloc.state.shouldRedirect, isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 90));
      expect(bloc.state.secondsRemaining, 0);
      expect(bloc.state.shouldRedirect, isTrue);

      await bloc.close();
    });

    test('cancels active timer on close without throwing', () async {
      final bloc = ThankYouBloc(
        initialSeconds: 3,
        tickDuration: const Duration(milliseconds: 20),
      )..add(const ThankYouStarted());

      await bloc.close();
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(bloc.isClosed, isTrue);
    });
  });
}
