import 'package:equatable/equatable.dart';

sealed class ExportEvent extends Equatable {
  const ExportEvent();

  @override
  List<Object?> get props => [];
}

final class ExportStatusRequested extends ExportEvent {
  const ExportStatusRequested();
}
