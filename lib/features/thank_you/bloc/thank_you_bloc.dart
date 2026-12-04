import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/services/export_service.dart';
import 'thank_you_event.dart';
import 'thank_you_state.dart';

class ThankYouBloc extends Bloc<ThankYouEvent, ThankYouState> {
  ThankYouBloc({required ExportService exportService})
      : _exportService = exportService,
        super(const ThankYouState()) {
    on<ThankYouLoaded>(_onLoaded);
  }

  final ExportService _exportService;

  Future<void> _onLoaded(
    ThankYouLoaded event,
    Emitter<ThankYouState> emit,
  ) async {
    final count = await _exportService.getPendingExportCount();
    emit(ThankYouState(savedCount: count));
  }
}
