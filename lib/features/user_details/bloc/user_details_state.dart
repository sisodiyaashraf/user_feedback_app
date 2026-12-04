import 'package:equatable/equatable.dart';

final class UserDetailsState extends Equatable {
  const UserDetailsState({this.deviceModel = ''});

  final String deviceModel;

  @override
  List<Object?> get props => [deviceModel];
}
