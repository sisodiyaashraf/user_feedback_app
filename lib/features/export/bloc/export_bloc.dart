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
       super(const ExportIdle()) {
    on<ExportStarted>(_onStarted);
    on<ExportRequested>(_onExportRequested);
  }

  final BiometricService _biometricService;
  final DatabaseService _databaseService;
  final ExportService _exportService;

  Future<void> _onStarted(
    ExportStarted event,
    Emitter<ExportState> emit,
  ) async {
    try {
      final count = await _databaseService.getCount();
      emit(ExportIdle(entryCount: count));
    } catch (_) {
      emit(const ExportIdle());
    }
  }

  Future<void> _onExportRequested(
    ExportRequested event,
    Emitter<ExportState> emit,
  ) async {
    emit(const ExportAuthenticating());

    final authResult = await _biometricService.authenticate();
    if (!authResult.isAuthenticated) {
      emit(ExportFailure(
        authResult.errorMessage ?? 'Biometric or device unlock is required.',
      ));
      return;
    }

    emit(const ExportInProgress());

    try {
      final entries = await _databaseService.getAllFeedback();
      if (entries.isEmpty) {
        emit(const ExportEmpty());
        return;
      }

      final path = await _exportService.exportFeedbackToCsv(entries);
      emit(ExportSuccess(path));
    } catch (_) {
      emit(const ExportFailure('Failed to export CSV to Downloads.'));
    }
  }
}
