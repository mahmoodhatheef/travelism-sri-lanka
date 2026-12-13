import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_exception.dart';

/// Talks to Firebase Authentication.
///
/// This is the ONLY file that imports firebase_auth. Everything else uses
/// this service, so Firebase details stay in one place and the rest of the
/// app only sees friendly [AppException] messages.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  /// Emits the signed-in user (or null) whenever sign-in state OR the
  /// profile (e.g. display name) changes.
  Stream<User?> userChanges() => _auth.userChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signIn({required String email, required String password}) {
    return _guard(() async {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    });
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await credential.user?.updateDisplayName(name.trim());
      await credential.user?.reload();
    });
  }

  Future<void> sendPasswordReset(String email) {
    return _guard(() async {
      await _auth.sendPasswordResetEmail(email: email.trim());
    });
  }

  /// Updates the display name stored in Firebase Authentication.
  Future<void> updateDisplayName(String name) {
    return _guard(() async {
      await _auth.currentUser?.updateDisplayName(name.trim());
      await _auth.currentUser?.reload();
    });
  }

  Future<void> signOut() => _auth.signOut();

  /// ID token sent in the `Authorization: Bearer` header to the Firestore
  /// REST API. Firebase refreshes it automatically when it expires.
  Future<String?> getIdToken() async {
    final user = _auth.currentUser;
    if (user == null) {
      return null;
    }
    return user.getIdToken();
  }

  /// Runs a Firebase call and converts any failure into an [AppException].
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AppException(_friendlyMessage(e.code), code: e.code);
    } catch (_) {
      throw const AppException('Something went wrong. Please try again.');
    }
  }

  static String _friendlyMessage(String code) {
    switch (code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Please choose a stronger password.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'operation-not-allowed':
        return 'Email sign-in is not enabled in the Firebase console.';
      default:
        return 'Something went wrong ($code). Please try again.';
    }
  }
}
