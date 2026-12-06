import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/utils/app_logger.dart';

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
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
      if (error.code == GoogleSignInExceptionCode.canceled) {
        AppLogger.auth('signIn canceled by user');
        return null;
      }
      AppLogger.auth('signIn google error code=${error.code.name}');
      throw AuthException(error.description ?? 'Google Sign-In failed.');
    } on FirebaseAuthException catch (error) {
      AppLogger.auth('signIn firebase error code=${error.code}');
      throw AuthException(error.message ?? 'Firebase authentication failed.');
    }
  }

  Future<void> signOut() async {
    AppLogger.auth('signOut owner=${AppLogger.maskEmail(currentUserEmail)}');
    await _ensureGoogleInitialized();
    await GoogleSignIn.instance.signOut();
    await _auth?.signOut();
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) {
      return;
    }
    await GoogleSignIn.instance.initialize();
    _googleInitialized = true;
  }
}
