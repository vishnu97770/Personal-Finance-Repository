import 'money.dart';

/// Form validators. Each returns an error message, or `null` when valid,
/// which is exactly the contract `TextFormField.validator` expects.
abstract final class Validators {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static const int minPasswordLength = 6;
  static const int maxNameLength = 40;
  static const int maxNoteLength = 120;

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your email.';
    if (!_emailPattern.hasMatch(v)) return 'Please enter a valid email address.';
    return null;
  }

  /// Sign-up rule: a minimum length. Sign-in only checks it is not empty, so
  /// accounts created under older rules can still log in.
  static String? newPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please enter a password.';
    if (v.length < minPasswordLength) {
      return 'Password must be at least $minPasswordLength characters.';
    }
    return null;
  }

  static String? existingPassword(String? value) =>
      (value ?? '').isEmpty ? 'Please enter your password.' : null;

  static String? name(String? value, {String field = 'Name'}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter a ${field.toLowerCase()}.';
    if (v.length > maxNameLength) {
      return '$field must be at most $maxNameLength characters.';
    }
    return null;
  }

  /// Validates a positive money amount typed by the user.
  static String? amount(String? value, {bool allowZero = false}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter an amount.';
    final minor = Money.parseToMinor(v);
    if (minor == null) return 'Enter a valid amount (up to 2 decimals).';
    if (minor == 0 && !allowZero) return 'Amount must be greater than zero.';
    if (minor > Money.maxInputMinor) return 'That amount is too large.';
    return null;
  }

  static String? note(String? value) {
    if ((value ?? '').trim().length > maxNoteLength) {
      return 'Note must be at most $maxNoteLength characters.';
    }
    return null;
  }
}
