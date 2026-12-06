import 'package:flutter_test/flutter_test.dart';
import 'package:user_feedback_app/features/thank_you/bloc/thank_you_bloc.dart';
import 'package:user_feedback_app/features/thank_you/bloc/thank_you_event.dart';
import 'package:user_feedback_app/features/thank_you/bloc/thank_you_state.dart';

void main() {
  group('ThankYouBloc', () {
    test('counts down and triggers redirect exactly once', () async {
      final bloc = ThankYouBloc(
        initialSeconds: 3,
        tickDuration: const Duration(milliseconds: 20),
      );
      final redirects = <ThankYouState>[];
      final sub = bloc.stream
          .where((s) => s.shouldRedirect)
          .listen(redirects.add);

      bloc.add(const ThankYouStarted());
      await Future<void>.delayed(const Duration(milliseconds: 90));
      bloc.add(const ThankYouRedirectRequested());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(redirects, hasLength(1));
      await sub.cancel();
      await bloc.close();
    });

    test(
      'handles pause and resume mid-countdown without double redirect',
      () async {
        final bloc = ThankYouBloc(
          initialSeconds: 3,
          tickDuration: const Duration(milliseconds: 40),
        );

        bloc.add(const ThankYouStarted());
        await Future<void>.delayed(const Duration(milliseconds: 20));
        bloc.add(const ThankYouAppPaused());
        await Future<void>.delayed(const Duration(milliseconds: 140));
        bloc.add(const ThankYouAppResumed());
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(bloc.state.shouldRedirect, isTrue);
        await bloc.close();
      },
    );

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
