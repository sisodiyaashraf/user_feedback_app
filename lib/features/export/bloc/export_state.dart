import 'package:equatable/equatable.dart';

sealed class ExportState extends Equatable {
  const ExportState();

  @override
  List<Object?> get props => [];
}

final class ExportIdle extends ExportState {
  const ExportIdle({this.entryCount});

  final int? entryCount;

  @override
  List<Object?> get props => [entryCount];
}

final class ExportAuthenticating extends ExportState {
  const ExportAuthenticating();
}

final class ExportInProgress extends ExportState {
  const ExportInProgress();
}

final class ExportSuccess extends ExportState {
  const ExportSuccess(this.path);

  final String path;

  @override
  List<Object?> get props => [path];
}

final class ExportFailure extends ExportState {
  const ExportFailure(this.reason);

  final String reason;

  @override
  List<Object?> get props => [reason];
}

final class ExportEmpty extends ExportState {
  const ExportEmpty();
}
