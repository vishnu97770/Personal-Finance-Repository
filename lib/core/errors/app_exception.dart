import 'package:sqflite/sqflite.dart';

/// An expected failure whose [message] is safe to show to the user,
/// e.g. "Invalid email or password."
class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Converts any error into a sentence a user can understand, so raw
/// exceptions (stack traces, SQL errors) never reach the screen.
String userFriendlyMessage(Object error) {
  if (error is AppException) return error.message;
  if (error is DatabaseException) {
    if (error.isUniqueConstraintError()) {
      return 'This item already exists.';
    }
    return 'Something went wrong while accessing your data. Please try again.';
  }
  return 'Something went wrong. Please try again.';
}
