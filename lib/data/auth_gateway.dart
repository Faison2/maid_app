import 'package:firebase_auth/firebase_auth.dart';

/// Thrown by sign-in / sign-up so screens can show a message.
class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The few account operations the app needs. [FirebaseAuthGateway] is the
/// real one; tests pass an in-memory fake.
abstract class AuthGateway {
  /// Uid of the account signed in on this device, if any.
  String? get currentUid;

  /// Creates the account and signs it in; returns its uid.
  Future<String> signUp({required String email, required String password});

  /// Signs in; returns the uid.
  Future<String> signIn({required String email, required String password});

  Future<void> signOut();

  Future<void> sendPasswordReset(String email);

  /// Removes the account that is signed in now. Used to undo a sign-up whose
  /// profile could not be saved, so the same email can be used again.
  Future<void> deleteCurrentUser();
}

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway([FirebaseAuth? auth])
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  Future<String> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return cred.user!.uid;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
  }

  @override
  Future<String> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return cred.user!.uid;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> deleteCurrentUser() async {
    await _auth.currentUser?.delete();
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
  }

  static String _message(FirebaseAuthException e) => switch (e.code) {
    'email-already-in-use' => 'An account with that email already exists.',
    'invalid-email' => 'That email address does not look right.',
    'weak-password' => 'Choose a stronger password (at least 6 characters).',
    'user-not-found' => 'No account found for that email. Try signing up.',
    'wrong-password' ||
    'invalid-credential' ||
    'INVALID_LOGIN_CREDENTIALS' => 'Incorrect email or password.',
    'user-disabled' => 'This account has been disabled.',
    'too-many-requests' => 'Too many attempts. Please wait and try again.',
    'network-request-failed' => 'No internet connection. Please try again.',
    'operation-not-allowed' => 'Email sign-in is not enabled for this app yet.',
    'configuration-not-found' || 'CONFIGURATION_NOT_FOUND' =>
      'Sign-in is not set up for this app yet. '
          'Please try again later.',
    _ =>
      (e.message ?? '').contains('CONFIGURATION_NOT_FOUND')
          ? 'Sign-in is not set up for this app yet. Please try again later.'
          : 'Something went wrong (${e.code}). Please try again.',
  };
}
