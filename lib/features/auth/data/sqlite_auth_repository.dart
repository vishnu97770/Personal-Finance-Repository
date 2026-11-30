import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';
import '../domain/password_hasher.dart';

class SqliteAuthRepository implements AuthRepository {
  SqliteAuthRepository(this._database, this._hasher);

  final AppDatabase _database;
  final PasswordHasher _hasher;

  static const _invalidCredentials = AppException('Invalid email or password.');

  @override
  Future<AppUser> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalize(email);
    if (await findByEmail(normalizedEmail) != null) {
      throw const AppException('An account with this email already exists.');
    }
    final id = await _database.db.insert('users', {
      'email': normalizedEmail,
      'password': _hasher.hash(password),
      'username': username.trim(),
    });
    return AppUser(id: id, email: normalizedEmail, username: username.trim());
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) async {
    final row = await _rowByEmail(_normalize(email));
    if (row == null) throw _invalidCredentials;

    final stored = row['password'] as String;
    final id = row['id'] as int;

    if (_hasher.isLegacy(stored)) {
      // Account from an older version with a plain-text password: verify it
      // once, then upgrade it to a hash transparently.
      if (stored != password) throw _invalidCredentials;
      await _database.db.update(
        'users',
        {'password': _hasher.hash(password)},
        where: 'id = ?',
        whereArgs: [id],
      );
    } else if (!_hasher.verify(password, stored)) {
      throw _invalidCredentials;
    }
    return _toUser(row);
  }

  @override
  Future<AppUser?> findById(int id) async {
    final rows = await _database.db.query('users', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : _toUser(rows.first);
  }

  @override
  Future<AppUser?> findByEmail(String email) async {
    final row = await _rowByEmail(_normalize(email));
    return row == null ? null : _toUser(row);
  }

  @override
  Future<AppUser> updateUsername(int id, String username) async {
    await _database.db.update(
      'users',
      {'username': username.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
    final user = await findById(id);
    if (user == null) throw const AppException('Account not found.');
    return user;
  }

  Future<Map<String, Object?>?> _rowByEmail(String email) async {
    // LOWER() also matches accounts created before emails were normalized.
    final rows = await _database.db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [email],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  static String _normalize(String email) => email.trim().toLowerCase();

  static AppUser _toUser(Map<String, Object?> row) => AppUser(
    id: row['id'] as int,
    email: row['email'] as String,
    username: (row['username'] as String?) ?? '',
  );
}
