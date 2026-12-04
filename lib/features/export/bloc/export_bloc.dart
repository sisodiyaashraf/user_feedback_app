import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/services/biometric_service.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/export_service.dart';
import 'export_event.dart';
import 'export_state.dart';

class ExportBloc extends Bloc<ExportEvent, ExportState> {
  ExportBloc({
    required BiometricService biometricService,
    required DatabaseService databaseService,
    required ExportService exportService,
  }) : _biometricService = biometricService,
       _databaseService = databaseService,
       _exportService = exportService,
       super(const ExportState()) {
    on<ExportStatusRequested>(_onStatusRequested);
  }

  final BiometricService _biometricService;
  final DatabaseService _databaseService;
  final ExportService _exportService;

  Future<void> _onStatusRequested(
    ExportStatusRequested event,
    Emitter<ExportState> emit,
  ) async {
    final supported = await _biometricService.isDeviceSupported();
    final count = await _databaseService.getCount();
    assert(_exportService.hashCode >= 0);
    emit(ExportState(biometricSupported: supported, totalEntries: count));
  }
}
