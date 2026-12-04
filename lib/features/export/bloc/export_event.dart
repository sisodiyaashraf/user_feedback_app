import 'package:equatable/equatable.dart';

sealed class ExportEvent extends Equatable {
  const ExportEvent();

  @override
  List<Object?> get props => [];
}

final class ExportStarted extends ExportEvent {
  const ExportStarted();
}

final class ExportRequested extends ExportEvent {
  const ExportRequested();
}
