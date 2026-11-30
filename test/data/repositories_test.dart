import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance/core/database/app_database.dart';
import 'package:personal_finance/core/errors/app_exception.dart';
import 'package:personal_finance/features/auth/data/sqlite_auth_repository.dart';
import 'package:personal_finance/features/auth/domain/password_hasher.dart';
import 'package:personal_finance/features/goals/data/sqlite_goal_repository.dart';
import 'package:personal_finance/features/goals/domain/savings_goal.dart';
import 'package:personal_finance/features/transactions/data/sqlite_transaction_repository.dart';
import 'package:personal_finance/features/transactions/domain/finance_transaction.dart';

import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late SqliteAuthRepository auth;
  late int alice;
  late int bob;

  setUp(() async {
    database = await openTestDatabase();
    // Few iterations keep the tests fast; the algorithm is the same.
    auth = SqliteAuthRepository(database, PasswordHasher(iterations: 10));
    alice = (await auth.signUp(
      username: 'Alice',
      email: 'alice@example.com',
      password: 'secret123',
    )).id;
    bob = (await auth.signUp(username: 'Bob', email: 'bob@example.com', password: 'secret123')).id;
  });

  tearDown(() => database.close());

  group('SqliteAuthRepository', () {
    test('stores a hash, never the plain password', () async {
      final rows = await database.db.query('users', where: 'id = ?', whereArgs: [alice]);
      expect(rows.single['password'], isNot('secret123'));
    });

    test('signs in case-insensitively and rejects a wrong password', () async {
      final user = await auth.signIn(email: '  ALICE@example.com ', password: 'secret123');
      expect(user.id, alice);
      expect(
        () => auth.signIn(email: 'alice@example.com', password: 'wrong'),
        throwsA(isA<AppException>()),
      );
      expect(
        () => auth.signIn(email: 'nobody@example.com', password: 'secret123'),
        throwsA(isA<AppException>()),
      );
    });

    test('rejects a duplicate email', () {
      expect(
        () => auth.signUp(username: 'A2', email: 'Alice@Example.com', password: 'x1234567'),
        throwsA(isA<AppException>()),
      );
    });

    test('upgrades a legacy plain-text password on first sign-in', () async {
      await database.db.update(
        'users',
        {'password': 'oldpass1'},
        where: 'id = ?',
        whereArgs: [alice],
      );

      await auth.signIn(email: 'alice@example.com', password: 'oldpass1');

      final stored =
          (await database.db.query('users', where: 'id = ?', whereArgs: [alice])).single['password']
              as String;
      expect(stored, isNot('oldpass1'));
      // The upgraded hash still accepts the same password.
      expect((await auth.signIn(email: 'alice@example.com', password: 'oldpass1')).id, alice);
    });

    test('updates the username', () async {
      final user = await auth.updateUsername(alice, '  Alice Smith ');
      expect(user.username, 'Alice Smith');
    });
  });

  group('SqliteTransactionRepository', () {
    late SqliteTransactionRepository repo;

    FinanceTransaction expense(int minor, DateTime date, {String note = ''}) => FinanceTransaction(
      type: TransactionType.expense,
      amountMinor: minor,
      category: TransactionCategory.food,
      date: date,
      note: note,
    );

    setUp(() => repo = SqliteTransactionRepository(database));

    test('round-trips every field and returns newest first', () async {
      final older = await repo.insert(alice, expense(1250, DateTime(2026, 11, 1), note: 'Lunch'));
      final newer = await repo.insert(
        alice,
        FinanceTransaction(
          type: TransactionType.income,
          amountMinor: 5000000,
          category: TransactionCategory.salary,
          date: DateTime(2026, 11, 28),
        ),
      );

      final all = await repo.fetchAll(alice);
      expect(all, [newer, older]);
      expect(all.last.note, 'Lunch');
      expect(all.last.amountMinor, 1250);
    });

    test("one user never sees or changes another user's data", () async {
      final saved = await repo.insert(alice, expense(500, DateTime(2026, 11, 2)));

      expect(await repo.fetchAll(bob), isEmpty);

      await repo.delete(bob, saved.id!);
      await repo.deleteAll(bob);
      expect(await repo.fetchAll(alice), hasLength(1));

      expect(() => repo.update(bob, saved.copyWith(amountMinor: 1)), throwsA(isA<AppException>()));
    });

    test('update, delete, and undo re-insert with the same id', () async {
      final saved = await repo.insert(alice, expense(500, DateTime(2026, 11, 2)));

      await repo.update(alice, saved.copyWith(amountMinor: 750, note: 'Dinner'));
      expect((await repo.fetchAll(alice)).single.amountMinor, 750);

      await repo.delete(alice, saved.id!);
      expect(await repo.fetchAll(alice), isEmpty);

      final restored = await repo.insert(alice, saved);
      expect(restored.id, saved.id);
    });

    test('deleteAll only clears the given user', () async {
      await repo.insert(alice, expense(100, DateTime(2026, 11, 3)));
      await repo.insert(bob, expense(200, DateTime(2026, 11, 3)));

      await repo.deleteAll(alice);

      expect(await repo.fetchAll(alice), isEmpty);
      expect(await repo.fetchAll(bob), hasLength(1));
    });

    test('the database rejects non-positive amounts', () {
      expect(
        () => database.db.insert('transactions', {
          'user_id': alice,
          'type': 'expense',
          'amount_minor': 0,
          'category': 'food',
          'date_ms': 0,
          'created_at_ms': 0,
        }),
        throwsA(anything),
      );
    });
  });

  group('SqliteGoalRepository', () {
    late SqliteGoalRepository repo;

    SavingsGoal goal(String name, {int saved = 0, int day = 1}) => SavingsGoal(
      name: name,
      targetMinor: 10000,
      savedMinor: saved,
      deadline: DateTime(2027, 6, 1),
      icon: GoalIcon.travel,
      createdAt: DateTime(2026, 1, day),
    );

    setUp(() => repo = SqliteGoalRepository(database));

    test('round-trips fields and lists unfinished goals first', () async {
      final done = await repo.insert(alice, goal('Phone', saved: 10000, day: 1));
      final open = await repo.insert(alice, goal('Trip', day: 2));

      final all = await repo.fetchAll(alice);
      expect(all.map((g) => g.id), [open.id, done.id]);
      expect(all.first.icon, GoalIcon.travel);
      expect(all.first.deadline, DateTime(2027, 6, 1));
    });

    test('is scoped per user', () async {
      final saved = await repo.insert(alice, goal('Trip'));
      expect(await repo.fetchAll(bob), isEmpty);
      await repo.delete(bob, saved.id!);
      expect(await repo.fetchAll(alice), hasLength(1));
    });

    test('saves money added to a goal', () async {
      final saved = await repo.insert(alice, goal('Trip'));
      await repo.update(alice, saved.copyWith(savedMinor: 4000));
      expect((await repo.fetchAll(alice)).single.savedMinor, 4000);
    });
  });
}
