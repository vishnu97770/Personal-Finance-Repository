import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Salted PBKDF2-HMAC-SHA256 password hashing for the local account store.
///
/// Stored format: `pbkdf2$<iterations>$<salt base64>$<hash base64>`.
///
/// Why: earlier versions saved passwords in plain text. A salt makes equal
/// passwords produce different hashes, and many iterations make brute-force
/// guessing slow. (A production app with a backend would delegate auth to a
/// server or a service such as Firebase Auth.)
class PasswordHasher {
  PasswordHasher({this.iterations = 10000, Random? random}) : _random = random ?? Random.secure();

  final int iterations;
  final Random _random;

  static const _prefix = 'pbkdf2';

  String hash(String password) {
    final salt = Uint8List.fromList(List<int>.generate(16, (_) => _random.nextInt(256)));
    final derived = _pbkdf2(utf8.encode(password), salt, iterations);
    return '$_prefix\$$iterations\$${base64Encode(salt)}\$${base64Encode(derived)}';
  }

  bool verify(String password, String stored) {
    final parts = stored.split(r'$');
    if (parts.length != 4 || parts[0] != _prefix) return false;
    final rounds = int.tryParse(parts[1]);
    if (rounds == null || rounds <= 0) return false;
    final salt = base64Decode(parts[2]);
    final expected = base64Decode(parts[3]);
    final actual = _pbkdf2(utf8.encode(password), salt, rounds);
    return _constantTimeEquals(actual, expected);
  }

  /// True for passwords saved by older app versions (plain text).
  bool isLegacy(String stored) => !stored.startsWith('$_prefix\$');

  /// PBKDF2 with a single 32-byte output block (RFC 8018).
  static List<int> _pbkdf2(List<int> password, List<int> salt, int rounds) {
    final hmac = Hmac(sha256, password);
    var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = List<int>.of(u);
    for (var i = 1; i < rounds; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return result;
  }

  /// Compares without exiting early, so timing does not leak how many
  /// leading bytes matched.
  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
