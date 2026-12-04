import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/services/auth_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthService authService})
      : _authService = authService,
        super(const AuthInitial()) {
    on<AuthStatusChecked>(_onStatusChecked);
  }

  final AuthService _authService;

  void _onStatusChecked(AuthStatusChecked event, Emitter<AuthState> emit) {
    final user = _authService.currentUser;
    if (user != null) {
      emit(AuthAuthenticated(user.email ?? ''));
      return;
    }
    emit(const AuthUnauthenticated());
  }
}
