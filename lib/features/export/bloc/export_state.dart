import 'package:equatable/equatable.dart';

final class ExportState extends Equatable {
  const ExportState({this.biometricSupported = false, this.totalEntries = 0});

  final bool biometricSupported;
  final int totalEntries;

  @override
  List<Object?> get props => [biometricSupported, totalEntries];
}
