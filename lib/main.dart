import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app.dart';
import 'core/di/service_locator.dart';
import 'core/utils/app_bloc_observer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeFirebase();
  await setupServiceLocator();
  Bloc.observer = AppBlocObserver();
  runApp(const UserFeedbackApp());
}

Future<void> _initializeFirebase() async {
  try {
    await Firebase.initializeApp();
  } on FirebaseException catch (error) {
    if (kDebugMode) {
      debugPrint('Firebase initialization skipped: ${error.message}');
    }
  }
}
