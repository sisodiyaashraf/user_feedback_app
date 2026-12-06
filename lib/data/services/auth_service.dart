import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/utils/app_logger.dart';
import 'auth_error_mapper.dart';
import 'media_store_channel.dart';

export 'auth_error_mapper.dart' show AuthException;

class AuthService {
  AuthService({MediaStoreChannel? mediaStoreChannel})
    : _mediaStore = mediaStoreChannel ?? MediaStoreChannel();

  final MediaStoreChannel _mediaStore;
  bool _googleInitialized = false;

  FirebaseAuth? get _auth =>
      Firebase.apps.isNotEmpty ? FirebaseAuth.instance : null;

  bool get isSignedIn => _auth?.currentUser != null;

  User? get currentUser => _auth?.currentUser;

  String? get currentUserEmail => _auth?.currentUser?.email;

  Stream<User?> get authStateChanges =>
      _auth?.authStateChanges() ?? const Stream<User?>.empty();

  Future<User?> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) {
      throw const AuthException(
        'Firebase is not configured. Add google-services.json first.',
      );
    }

    final playStatus = await _mediaStore.checkPlayServices();
    if (!playStatus.available) {
      AppLogger.auth('playServices=unavailable status=${playStatus.statusName}');
      throw const AuthException(
        'Google Play Services is missing or outdated on this device.',
      );
    }

    await _ensureGoogleInitialized();

    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthException('Missing Google authentication token.');
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCredential = await auth.signInWithCredential(credential);
      AppLogger.auth(
        'signIn success owner=${AppLogger.maskEmail(userCredential.user?.email)}',
      );
      return userCredential.user;
    } on GoogleSignInException catch (error) {
      final mapped = mapGoogleSignInException(error);
      if (mapped == null) return null;
      throw mapped;
    } on FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    } catch (error) {
      throw mapUnexpectedAuthError(error);
    }
  }

  Future<void> signOut() async {
    AppLogger.auth('signOut owner=${AppLogger.maskEmail(currentUserEmail)}');
    await _ensureGoogleInitialized();
    await GoogleSignIn.instance.signOut();
    await _auth?.signOut();
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize();
    _googleInitialized = true;
  }
}
