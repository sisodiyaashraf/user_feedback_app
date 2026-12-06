import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/app_logger.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/biometric_service.dart';
import '../../../data/services/export_service.dart';
import 'export_event.dart';
import 'export_state.dart';

class ExportBloc extends Bloc<ExportEvent, ExportState> {
  ExportBloc({
    required BiometricService biometricService,
    required FeedbackRepository feedbackRepository,
    required ExportService exportService,
    required AuthService authService,
  }) : _biometricService = biometricService,
       _feedbackRepository = feedbackRepository,
       _exportService = exportService,
       _authService = authService,
       super(const ExportIdle()) {
    on<ExportStarted>(_onStarted);
    on<ExportRequested>(_onExportRequested);
  }

  final BiometricService _biometricService;
  final FeedbackRepository _feedbackRepository;
  final ExportService _exportService;
  final AuthService _authService;

  Future<void> _onStarted(
    ExportStarted event,
    Emitter<ExportState> emit,
  ) async {
    final ownerEmail = _authService.currentUserEmail;
    if (ownerEmail == null || ownerEmail.isEmpty) {
      emit(const ExportIdle());
      return;
    }
    try {
      final count = await _feedbackRepository.countAll(ownerEmail);
      emit(ExportIdle(entryCount: count));
    } catch (_) {
      emit(const ExportIdle());
    }
  }

  Future<void> _onExportRequested(
    ExportRequested event,
    Emitter<ExportState> emit,
  ) async {
    final ownerEmail = _authService.currentUserEmail;
    if (ownerEmail == null || ownerEmail.isEmpty) {
      emit(
        const ExportFailure('Sign in as the device owner to export feedback.'),
      );
      return;
    }

    try {
      final count = await _feedbackRepository.countAll(ownerEmail);
      if (count == 0) {
        AppLogger.export('empty owner=${AppLogger.maskEmail(ownerEmail)}');
        emit(const ExportEmpty());
        return;
      }
    } catch (_) {
      emit(const ExportFailure('Unable to check stored feedback entries.'));
      return;
    }

    emit(const ExportAuthenticating());

    final authResult = await _biometricService.authenticate();
    if (!authResult.isAuthenticated) {
      AppLogger.export('biometric=${authResult.status.name}');
      emit(
        ExportFailure(
          authResult.errorMessage ?? 'Biometric or device unlock is required.',
        ),
      );
      return;
    }

    emit(const ExportInProgress());

    try {
      final entries = await _feedbackRepository.getAllFeedback(ownerEmail);
      if (entries.isEmpty) {
        emit(const ExportEmpty());
        return;
      }

      AppLogger.export('biometric=success entries=${entries.length}');
      final path = await _exportService.exportFeedbackToCsv(entries);
      emit(ExportSuccess(path));
    } on AppFailure catch (failure) {
      emit(ExportFailure(failure.message));
    } catch (_) {
      emit(const ExportFailure('Failed to export CSV to Downloads.'));
    }
  }
}
