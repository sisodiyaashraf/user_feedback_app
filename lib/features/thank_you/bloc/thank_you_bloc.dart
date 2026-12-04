import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/services/database_service.dart';
import 'thank_you_event.dart';
import 'thank_you_state.dart';

class ThankYouBloc extends Bloc<ThankYouEvent, ThankYouState> {
  ThankYouBloc({required DatabaseService databaseService})
    : _databaseService = databaseService,
      super(const ThankYouState()) {
    on<ThankYouLoaded>(_onLoaded);
  }

  final DatabaseService _databaseService;

  Future<void> _onLoaded(
    ThankYouLoaded event,
    Emitter<ThankYouState> emit,
  ) async {
    final count = await _databaseService.getCount();
    emit(ThankYouState(savedCount: count));
  }
}
