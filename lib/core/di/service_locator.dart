import 'package:get_it/get_it.dart';

import '../../data/services/auth_service.dart';
import '../../data/services/biometric_service.dart';
import '../../data/services/database_service.dart';
import '../../data/services/device_service.dart';
import '../../data/services/export_service.dart';
import '../../data/services/media_service.dart';
import '../../data/services/media_store_channel.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/export/bloc/export_bloc.dart';
import '../../features/feedback_form/bloc/feedback_form_bloc.dart';
import '../../features/thank_you/bloc/thank_you_bloc.dart';

final GetIt sl = GetIt.instance;

Future<void> setupServiceLocator() async {
  sl
    ..registerLazySingleton<MediaStoreChannel>(MediaStoreChannel.new)
    ..registerLazySingleton<AuthService>(AuthService.new)
    ..registerLazySingleton<DatabaseService>(DatabaseService.new)
    ..registerLazySingleton<MediaService>(
      () => MediaService(mediaStoreChannel: sl<MediaStoreChannel>()),
    )
    ..registerLazySingleton<ExportService>(
      () => ExportService(mediaStoreChannel: sl<MediaStoreChannel>()),
    )
    ..registerLazySingleton<BiometricService>(BiometricService.new)
    ..registerLazySingleton<DeviceService>(DeviceService.new)
    ..registerFactory<AuthBloc>(
      () => AuthBloc(authService: sl<AuthService>()),
    )
    ..registerFactory<FeedbackFormBloc>(
      () => FeedbackFormBloc(
        deviceService: sl<DeviceService>(),
        databaseService: sl<DatabaseService>(),
        authService: sl<AuthService>(),
        mediaService: sl<MediaService>(),
      ),
    )
    ..registerFactory<ThankYouBloc>(ThankYouBloc.new)
    ..registerFactory<ExportBloc>(
      () => ExportBloc(
        biometricService: sl<BiometricService>(),
        databaseService: sl<DatabaseService>(),
        exportService: sl<ExportService>(),
      ),
    );
}
