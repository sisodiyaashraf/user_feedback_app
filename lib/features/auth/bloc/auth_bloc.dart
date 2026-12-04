import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/services/auth_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthService authService})
    : _authService = authService,
      super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<GoogleSignInRequested>(_onGoogleSignInRequested);
    on<SignOutRequested>(_onSignOutRequested);
  }

  final AuthService _authService;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    final currentUser = _authService.currentUser;
    emit(
      currentUser != null
          ? Authenticated(currentUser)
          : const Unauthenticated(),
    );

    await emit.forEach<User?>(
      _authService.authStateChanges,
      onData: (user) =>
          user != null ? Authenticated(user) : const Unauthenticated(),
    );
  }

  Future<void> _onGoogleSignInRequested(
    GoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _authService.signInWithGoogle();
      if (user != null) {
        emit(Authenticated(user));
      } else {
        emit(const Unauthenticated());
      }
    } on AuthException catch (error) {
      emit(AuthFailure(error.message));
    } catch (_) {
      emit(const AuthFailure('Unable to sign in right now. Please try again.'));
    }
  }

  Future<void> _onSignOutRequested(
    SignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _authService.signOut();
      emit(const Unauthenticated());
    } catch (_) {
      emit(const AuthFailure('Failed to sign out. Please try again.'));
    }
  }
}
