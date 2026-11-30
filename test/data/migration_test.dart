import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:personal_finance/core/database/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Builds a database exactly as version 3 of the app left it, then opens it
/// with the current code and checks that the upgrade kept the user's data.
void main() {
  late Directory tempDir;
  late String path;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('finance_migration_');
    path = p.join(tempDir.path, 'legacy.db');
  });

  tearDown(() => tempDir.delete(recursive: true));

  Future<void> createV3Database({bool withUser = true}) async {
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT, email TEXT UNIQUE, password TEXT, username TEXT)',
          );
          await db.execute(
            'CREATE TABLE expenses (id INTEGER PRIMARY KEY AUTOINCREMENT, amount REAL, category TEXT, reason TEXT, colorValue INTEGER, dateMs INTEGER)',
          );
          await db.execute(
            'CREATE TABLE income (id INTEGER PRIMARY KEY AUTOINCREMENT, amount REAL, source TEXT, reason TEXT, colorValue INTEGER, dateMs INTEGER)',
          );
        },
      ),
    );
    if (withUser) {
      await db.insert('users', {
        'email': 'old@example.com',
        'password': 'plain123',
        'username': 'Old',
      });
    }
    final date = DateTime(2025, 3, 10).millisecondsSinceEpoch;
    // 0.1 + 0.2 style values: REAL amounts must become exact minor units.
    await db.insert('expenses', {
      'amount': 12.34,
      'category': 'Clothing',
      'reason': 'Shoes',
      'colorValue': 0,
      'dateMs': date,
    });
    await db.insert('expenses', {
      'amount': 99.99, 'category': 'Food', 'reason': 'Food', // blank note
      'colorValue': 0, 'dateMs': date,
    });
    await db.insert('income', {
      'amount': 50000.0,
      'source': 'Salary',
      'reason': 'March pay',
      'colorValue': 0,
      'dateMs': date,
    });
    await db.insert('income', {
      'amount': 10.0, 'source': 'Lottery', 'reason': '', // unknown source
      'colorValue': 0, 'dateMs': date,
    });
    await db.close();
  }

  Future<AppDatabase> openCurrent() =>
      AppDatabase.open(factory: databaseFactoryFfiNoIsolate, path: path);

  test('v3 → v4 moves legacy rows into transactions for the first user', () async {
    await createV3Database();
    final database = await openCurrent();
    addTearDown(database.close);

    expect(await database.db.getVersion(), AppDatabase.schemaVersion);

    final rows = await database.db.query('transactions', orderBy: 'id');
    expect(rows, hasLength(4));
    expect(rows.every((r) => r['user_id'] == 1), isTrue);

    expect(rows[0], containsPair('amount_minor', 1234));
    expect(rows[0], containsPair('category', 'shopping'));
    expect(rows[0], containsPair('note', 'Shoes'));

    expect(rows[1], containsPair('amount_minor', 9999));
    expect(rows[1], containsPair('note', '')); // category-as-reason dropped

    expect(rows[2], containsPair('type', 'income'));
    expect(rows[2], containsPair('amount_minor', 5000000));
    expect(rows[2], containsPair('category', 'salary'));

    expect(rows[3], containsPair('category', 'otherIncome'));

    // Old tables are gone; the existing account survives.
    final tables = (await database.db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    )).map((r) => r['name']).toSet();
    expect(tables, isNot(contains('expenses')));
    expect(tables, isNot(contains('income')));
    expect(tables, containsAll(['users', 'transactions', 'goals']));
    expect(await database.db.query('users'), hasLength(1));
  });

  test('legacy rows without any account are dropped, not orphaned', () async {
    await createV3Database(withUser: false);
    final database = await openCurrent();
    addTearDown(database.close);

    expect(await database.db.query('transactions'), isEmpty);
  });

  test('reopening an already-migrated database changes nothing', () async {
    await createV3Database();
    await (await openCurrent()).close();
    final database = await openCurrent();
    addTearDown(database.close);

    expect(await database.db.query('transactions'), hasLength(4));
  });
}
