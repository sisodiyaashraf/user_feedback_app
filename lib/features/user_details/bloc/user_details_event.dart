import 'package:equatable/equatable.dart';

sealed class UserDetailsEvent extends Equatable {
  const UserDetailsEvent();

  @override
  List<Object?> get props => [];
}

final class UserDetailsInitialized extends UserDetailsEvent {
  const UserDetailsInitialized();
}
