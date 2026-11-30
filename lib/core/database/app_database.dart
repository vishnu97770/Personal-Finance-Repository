import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show databaseFactoryFfi, sqfliteFfiInit;

/// Owns the SQLite connection, the schema and every schema migration.
///
/// Repositories receive an [AppDatabase] instead of opening the database
/// themselves, so tests can hand them an in-memory database.
class AppDatabase {
  AppDatabase._(this.db);

  /// The raw sqflite handle, used by repositories in the data layer only.
  final Database db;

  static const fileName = 'finance_app.db';

  /// Bump this and add a step to [_migrate] whenever the schema changes.
  ///
  /// History:
  ///  1 – users table
  ///  2 – separate `expenses` and `income` tables (amounts stored as REAL)
  ///  3 – `users.username` column
  ///  4 – unified `transactions` table with integer minor-unit amounts and a
  ///      `user_id` owner column, plus the `goals` table
  static const schemaVersion = 4;

  /// Opens (and creates or migrates) the database.
  ///
  /// [factory] and [path] are injectable for tests; the app uses the platform
  /// default (native sqflite on Android/iOS, FFI on desktop).
  static Future<AppDatabase> open({DatabaseFactory? factory, String? path}) async {
    final dbFactory = factory ?? _platformFactory();
    final dbPath = path ?? p.join(await dbFactory.getDatabasesPath(), fileName);
    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) => _createSchema(db),
        onUpgrade: _migrate,
      ),
    );
    return AppDatabase._(db);
  }

  Future<void> close() => db.close();

  static DatabaseFactory _platformFactory() {
    final isDesktop =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.macOS);
    if (isDesktop) {
      sqfliteFfiInit();
      return databaseFactoryFfi;
    }
    return databaseFactorySqflitePlugin;
  }

  // ─── Schema ───────────────────────────────────────────────────────────────

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        id       INTEGER PRIMARY KEY AUTOINCREMENT,
        email    TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        username TEXT NOT NULL DEFAULT ''
      )
    ''');
    await _createV4Tables(db);
  }

  static Future<void> _createV4Tables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE transactions (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id       INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        type          TEXT    NOT NULL CHECK (type IN ('income', 'expense')),
        amount_minor  INTEGER NOT NULL CHECK (amount_minor > 0),
        category      TEXT    NOT NULL,
        note          TEXT    NOT NULL DEFAULT '',
        date_ms       INTEGER NOT NULL,
        created_at_ms INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_transactions_user_date ON transactions(user_id, date_ms DESC)',
    );
    await db.execute('''
      CREATE TABLE goals (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id       INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        name          TEXT    NOT NULL,
        target_minor  INTEGER NOT NULL CHECK (target_minor > 0),
        saved_minor   INTEGER NOT NULL DEFAULT 0 CHECK (saved_minor >= 0),
        deadline_ms   INTEGER,
        icon          TEXT    NOT NULL DEFAULT 'savings',
        created_at_ms INTEGER NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_goals_user ON goals(user_id)');
  }

  // ─── Migrations ───────────────────────────────────────────────────────────

  static Future<void> _migrate(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3 && !await _columnExists(db, 'users', 'username')) {
      await db.execute("ALTER TABLE users ADD COLUMN username TEXT NOT NULL DEFAULT ''");
    }
    if (oldVersion < 4) {
      await db.transaction((txn) async {
        await _createV4Tables(txn);
        await _migrateLegacyTransactions(txn);
      });
    }
  }

  /// Moves rows from the v2/v3 `expenses` and `income` tables into
  /// `transactions`.
  ///
  /// Legacy rows had no owner, so they are assigned to the earliest
  /// registered account (the only account on almost every device). Amounts
  /// are converted from REAL to integer minor units (cents/paise).
  static Future<void> _migrateLegacyTransactions(Transaction txn) async {
    const expenseCategoryMap = {
      'Food': 'food',
      'Housing': 'housing',
      'Entertainment': 'entertainment',
      'Clothing': 'shopping',
      'Transport': 'transport',
    };
    const incomeCategoryMap = {
      'Salary': 'salary',
      'Freelance': 'freelance',
      'Investments': 'investment',
      'Bonus': 'bonus',
      'Gift': 'gift',
    };

    final owner = await txn.rawQuery('SELECT MIN(id) AS id FROM users');
    final ownerId = owner.first['id'] as int?;

    Future<void> copy(
      String table,
      String type,
      String categoryColumn,
      Map<String, String> categoryMap,
      String fallback,
    ) async {
      if (!await _tableExists(txn, table)) return;
      if (ownerId != null) {
        final rows = await txn.query(table);
        for (final row in rows) {
          final amount = (row['amount'] as num).toDouble();
          final minor = (amount * 100).round();
          if (minor <= 0) continue;
          final legacyCategory = row[categoryColumn] as String;
          final reason = (row['reason'] as String?) ?? '';
          final dateMs = row['dateMs'] as int;
          await txn.insert('transactions', {
            'user_id': ownerId,
            'type': type,
            'amount_minor': minor,
            'category': categoryMap[legacyCategory] ?? fallback,
            // The old UI stored the category name as the reason when the
            // user left it blank; that is not a real note.
            'note': reason == legacyCategory ? '' : reason,
            'date_ms': dateMs,
            'created_at_ms': dateMs,
          });
        }
      }
      await txn.execute('DROP TABLE $table');
    }

    await copy('expenses', 'expense', 'category', expenseCategoryMap, 'other');
    await copy('income', 'income', 'source', incomeCategoryMap, 'otherIncome');
  }

  static Future<bool> _tableExists(DatabaseExecutor db, String table) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      [table],
    );
    return rows.isNotEmpty;
  }

  static Future<bool> _columnExists(DatabaseExecutor db, String table, String column) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    return rows.any((r) => r['name'] == column);
  }
}
