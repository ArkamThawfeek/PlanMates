import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

/// A user-facing error with a friendly message.
class AppException implements Exception {
  const AppException(this.message);
  final String message;

  static const offline = AppException(
    'You are offline. This action needs an internet connection.',
  );

  @override
  String toString() => message;
}

/// Converts any error into a message that is safe to show to the user.
String friendlyError(Object error) {
  if (error is AppException) return error.message;
  if (error is FirebaseAuthException) return _authMessage(error.code);
  if (error is FirebaseException) return _firestoreMessage(error.code);
  if (error is TimeoutException) {
    return 'The request took too long. Check your connection and try again.';
  }
  return 'Something went wrong. Please try again.';
}

String _authMessage(String code) {
  switch (code) {
    case 'invalid-email':
      return 'That email address is not valid.';
    case 'user-disabled':
      return 'This account has been disabled.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'Incorrect email or password.';
    case 'email-already-in-use':
      return 'An account already exists with this email. Try signing in.';
    case 'weak-password':
      return 'Please choose a stronger password.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait a moment and try again.';
    case 'network-request-failed':
      return 'No internet connection. Please check your network.';
    case 'operation-not-allowed':
      return 'Email sign-in is not enabled for this app yet.';
    case 'requires-recent-login':
      return 'Please sign in again to continue.';
    default:
      return 'Authentication failed. Please try again.';
  }
}

String _firestoreMessage(String code) {
  switch (code) {
    case 'permission-denied':
      return 'You do not have permission to do that.';
    case 'unavailable':
      return 'The server is unavailable. Check your connection and try again.';
    case 'not-found':
      return 'That item no longer exists.';
    case 'deadline-exceeded':
      return 'The request took too long. Please try again.';
    case 'already-exists':
      return 'That item already exists.';
    default:
      return 'Could not reach the server. Please try again.';
  }
}
