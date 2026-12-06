import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app.dart';
import 'core/di/service_locator.dart';
import 'core/utils/app_bloc_observer.dart';
import 'core/utils/env_diagnostics.dart';
import 'data/services/auth_service.dart';
import 'data/services/biometric_service.dart';
import 'data/services/device_service.dart';
import 'data/services/form_draft_service.dart';
import 'data/services/media_store_channel.dart';
import 'data/services/pending_media_storage.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _installGlobalErrorHandlers();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await setupServiceLocator();
  final authService = sl<AuthService>();
  final restoredDraft = authService.isSignedIn
      ? await sl<FormDraftService>().loadDraftForOwner(
          authService.currentUserEmail,
        )
      : null;
  unawaited(
    sl<PendingMediaStorage>().cleanupOrphanFiles(
      activeDraftPaths: restoredDraft?.activeMediaPaths ?? const {},
    ),
  );
  if (kDebugMode) {
    unawaited(
      logDebugEnvironment(
        mediaStoreChannel: sl<MediaStoreChannel>(),
        deviceService: sl<DeviceService>(),
        biometricService: sl<BiometricService>(),
      ),
    );
  }
  Bloc.observer = AppBlocObserver();
  runApp(UserFeedbackApp(initialRestoredRoute: restoredDraft?.currentRoute));
}

void _installGlobalErrorHandlers() {
  FlutterError.onError = (details) {
    if (kDebugMode) FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) debugPrint('[UNCAUGHT] $error\n$stack');
    return true;
  };
  ErrorWidget.builder = (details) {
    if (kDebugMode) return ErrorWidget(details.exception);
    return const _ReleaseErrorFallback();
  };
}

class _ReleaseErrorFallback extends StatelessWidget {
  const _ReleaseErrorFallback();

  @override
  Widget build(BuildContext context) {
    return const Material(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, size: 40),
              SizedBox(height: 12),
              Text(
                'Something went wrong. Please restart or try again.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
