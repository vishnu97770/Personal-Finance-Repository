import 'package:flutter/services.dart';

/// Helpers for money stored as integer *minor units* (cents / paise).
///
/// Floating-point numbers cannot represent most decimal fractions exactly
/// (0.1 + 0.2 != 0.3), so all amounts in this app are integers and are only
/// converted to decimals for display.
abstract final class Money {
  /// Largest amount accepted from user input: 1,000,000,000.00.
  static const int maxInputMinor = 100000000000;

  static final RegExp _amountPattern = RegExp(r'^\d+(\.\d{0,2})?$');

  /// Parses user input such as `"1,250.5"` into minor units (`125050`).
  ///
  /// Returns `null` when the text is not a valid non-negative amount with at
  /// most two decimal places.
  static int? parseToMinor(String input) {
    final cleaned = input.trim().replaceAll(',', '');
    if (cleaned.isEmpty || !_amountPattern.hasMatch(cleaned)) return null;
    final parts = cleaned.split('.');
    final whole = int.tryParse(parts[0]);
    if (whole == null) return null;
    final fraction = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
    return whole * 100 + int.parse(fraction);
  }

  /// Formats minor units as a plain editable string: `125050` → `"1250.50"`,
  /// `120000` → `"1200"`.
  static String toInputText(int minor) {
    final whole = minor ~/ 100;
    final fraction = minor % 100;
    return fraction == 0 ? '$whole' : '$whole.${fraction.toString().padLeft(2, '0')}';
  }
}

/// Restricts a text field to a decimal number with at most [decimalDigits]
/// decimal places, so invalid input can never be typed in the first place.
class DecimalInputFormatter extends TextInputFormatter {
  DecimalInputFormatter({this.decimalDigits = 2, this.maxIntegerDigits = 9})
    : _pattern = RegExp('^\\d{0,$maxIntegerDigits}(\\.\\d{0,$decimalDigits})?\$');

  final int decimalDigits;
  final int maxIntegerDigits;
  final RegExp _pattern;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    return _pattern.hasMatch(newValue.text) ? newValue : oldValue;
  }
}
