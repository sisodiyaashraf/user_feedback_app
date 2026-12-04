import 'package:equatable/equatable.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}
