import 'package:firebase_auth/firebase_auth.dart';

/// Provides email and password authentication for the application.
class AuthService {
  AuthService({FirebaseAuth? firebaseAuth})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseAuth _firebaseAuth;

  Future<UserCredential> signUp({
    required String email,
    required String password,
  }) {
    return _perform(() {
      return _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    });
  }

  Future<UserCredential> login({
    required String email,
    required String password,
  }) {
    return _perform(() {
      return _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    });
  }

  Future<void> logout() {
    return _perform(_firebaseAuth.signOut);
  }

  Future<void> sendPasswordResetEmail({required String email}) {
    return _perform(() {
      return _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    });
  }

  Future<T> _perform<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on FirebaseAuthException catch (error, stackTrace) {
      Error.throwWithStackTrace(
        AuthServiceException.fromFirebaseAuthException(error),
        stackTrace,
      );
    }
  }
}

/// A user-readable authentication failure that retains its Firebase error code.
class AuthServiceException implements Exception {
  const AuthServiceException({required this.code, required this.message});

  factory AuthServiceException.fromFirebaseAuthException(
    FirebaseAuthException exception,
  ) {
    final message = switch (exception.code) {
      'invalid-email' => 'Enter a valid email address.',
      'email-already-in-use' => 'An account already exists for this email.',
      'weak-password' => 'Choose a stronger password.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'The email or password is incorrect.',
      'operation-not-allowed' =>
        'Email and password sign-in is not enabled for this project.',
      'too-many-requests' => 'Too many attempts. Wait a moment and try again.',
      'network-request-failed' =>
        'A network error occurred. Check your connection and try again.',
      'channel-error' => 'Check the email and password, then try again.',
      _ => 'Authentication failed. Please try again.',
    };

    return AuthServiceException(code: exception.code, message: message);
  }

  final String code;
  final String message;

  @override
  String toString() => 'AuthServiceException($code): $message';
}
