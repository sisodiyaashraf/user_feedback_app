import 'package:flutter_bloc/flutter_bloc.dart';

import 'bug_description_event.dart';
import 'bug_description_state.dart';

class BugDescriptionBloc
    extends Bloc<BugDescriptionEvent, BugDescriptionState> {
  BugDescriptionBloc() : super(const BugDescriptionState()) {
    on<BugDescriptionReset>(_onReset);
  }

  void _onReset(
    BugDescriptionReset event,
    Emitter<BugDescriptionState> emit,
  ) {
    emit(const BugDescriptionState());
  }
}
