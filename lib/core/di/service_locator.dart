import 'package:get_it/get_it.dart';

import '../../data/repositories/feedback_repository.dart';
import '../../data/repositories/sqlite_feedback_repository.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/biometric_service.dart';
import '../../data/services/database_service.dart';
import '../../data/services/device_service.dart';
import '../../data/services/export_service.dart';
import '../../data/services/form_draft_service.dart';
import '../../data/services/media_service.dart';
import '../../data/services/media_store_channel.dart';
import '../../data/services/pending_media_storage.dart';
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
    ..registerLazySingleton<FeedbackRepository>(
      () => SqliteFeedbackRepository(databaseService: sl<DatabaseService>()),
    )
    ..registerLazySingleton<PendingMediaStorage>(PendingMediaStorage.new)
    ..registerLazySingleton<MediaService>(
      () => MediaService(
        mediaStoreChannel: sl<MediaStoreChannel>(),
        pendingStorage: sl<PendingMediaStorage>(),
      ),
    )
    ..registerLazySingleton<ExportService>(
      () => ExportService(mediaStoreChannel: sl<MediaStoreChannel>()),
    )
    ..registerLazySingleton<BiometricService>(BiometricService.new)
    ..registerLazySingleton<DeviceService>(DeviceService.new)
    ..registerLazySingleton<FormDraftService>(FormDraftService.new)
    ..registerFactory<AuthBloc>(() => AuthBloc(authService: sl<AuthService>()))
    ..registerFactory<FeedbackFormBloc>(
      () => FeedbackFormBloc(
        deviceService: sl<DeviceService>(),
        feedbackRepository: sl<FeedbackRepository>(),
        authService: sl<AuthService>(),
        mediaService: sl<MediaService>(),
        draftService: sl<FormDraftService>(),
        pendingStorage: sl<PendingMediaStorage>(),
      ),
    )
    ..registerFactory<ThankYouBloc>(ThankYouBloc.new)
    ..registerFactory<ExportBloc>(
      () => ExportBloc(
        biometricService: sl<BiometricService>(),
        feedbackRepository: sl<FeedbackRepository>(),
        exportService: sl<ExportService>(),
        authService: sl<AuthService>(),
      ),
    );
}
