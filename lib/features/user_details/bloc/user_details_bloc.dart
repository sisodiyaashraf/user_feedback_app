import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/services/device_service.dart';
import 'user_details_event.dart';
import 'user_details_state.dart';

class UserDetailsBloc extends Bloc<UserDetailsEvent, UserDetailsState> {
  UserDetailsBloc({required DeviceService deviceService})
      : _deviceService = deviceService,
        super(const UserDetailsState()) {
    on<UserDetailsInitialized>(_onInitialized);
  }

  final DeviceService _deviceService;

  Future<void> _onInitialized(
    UserDetailsInitialized event,
    Emitter<UserDetailsState> emit,
  ) async {
    final model = await _deviceService.getDeviceModel();
    emit(UserDetailsState(deviceModel: model));
  }
}
