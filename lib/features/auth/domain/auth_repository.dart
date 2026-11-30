import 'app_user.dart';

/// Contract for account storage. The UI and controllers depend on this
/// abstraction, never on SQLite directly.
abstract interface class AuthRepository {
  /// Creates an account. Throws `AppException` if the email is taken.
  Future<AppUser> signUp({
    required String username,
    required String email,
    required String password,
  });

  /// Throws `AppException` when the credentials are wrong.
  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser?> findById(int id);
  Future<AppUser?> findByEmail(String email);
  Future<AppUser> updateUsername(int id, String username);
}
