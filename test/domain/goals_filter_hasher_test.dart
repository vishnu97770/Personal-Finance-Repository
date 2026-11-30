import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance/features/auth/domain/password_hasher.dart';
import 'package:personal_finance/features/goals/domain/savings_goal.dart';
import 'package:personal_finance/features/transactions/domain/finance_transaction.dart';
import 'package:personal_finance/features/transactions/domain/transaction_filter.dart';

void main() {
  group('SavingsGoal', () {
    final now = DateTime(2026, 11, 15);
    SavingsGoal goal({int saved = 0, DateTime? deadline}) => SavingsGoal(
      name: 'Laptop',
      targetMinor: 120000,
      savedMinor: saved,
      deadline: deadline,
      createdAt: DateTime(2026, 1, 1),
    );

    test('progress, remaining and completion', () {
      expect(goal(saved: 30000).progress, 0.25);
      expect(goal(saved: 30000).remainingMinor, 90000);
      expect(goal(saved: 30000).isCompleted, isFalse);
      // Saving more than the target caps progress at 100%.
      expect(goal(saved: 150000).progress, 1.0);
      expect(goal(saved: 150000).remainingMinor, 0);
      expect(goal(saved: 120000).isCompleted, isTrue);
    });

    test('monthly contribution counts the current month', () {
      // Nov, Dec, Jan, Feb → 4 saving months for 120000 remaining.
      final g = goal(deadline: DateTime(2027, 2, 28));
      expect(g.monthlyContributionNeeded(now), 30000);
      // Deadline later this month: everything is due now.
      expect(goal(deadline: DateTime(2026, 11, 30)).monthlyContributionNeeded(now), 120000);
    });

    test('no contribution without a deadline, when complete or overdue', () {
      expect(goal().monthlyContributionNeeded(now), isNull);
      expect(goal(saved: 120000, deadline: DateTime(2027)).monthlyContributionNeeded(now), isNull);
      final overdue = goal(deadline: DateTime(2026, 11, 1));
      expect(overdue.isOverdue(now), isTrue);
      expect(overdue.monthlyContributionNeeded(now), isNull);
      expect(overdue.daysLeft(now), -14);
    });
  });

  group('transaction filtering and grouping', () {
    final list = [
      FinanceTransaction(
        id: 3,
        type: TransactionType.expense,
        amountMinor: 500,
        category: TransactionCategory.food,
        note: 'Team lunch',
        date: DateTime(2026, 11, 2, 13),
      ),
      FinanceTransaction(
        id: 2,
        type: TransactionType.income,
        amountMinor: 9000,
        category: TransactionCategory.salary,
        date: DateTime(2026, 11, 2, 9),
      ),
      FinanceTransaction(
        id: 1,
        type: TransactionType.expense,
        amountMinor: 1500,
        category: TransactionCategory.transport,
        note: 'Cab',
        date: DateTime(2026, 11, 1),
      ),
    ];

    test('filters by type', () {
      expect(filterTransactions(list, type: TransactionType.expense).map((t) => t.id), [3, 1]);
      expect(filterTransactions(list, type: TransactionType.income).map((t) => t.id), [2]);
    });

    test('searches note and category label, case-insensitively', () {
      expect(filterTransactions(list, query: 'LUNCH').map((t) => t.id), [3]);
      expect(filterTransactions(list, query: 'transport').map((t) => t.id), [1]);
      expect(filterTransactions(list, query: 'zzz'), isEmpty);
    });

    test('groups by day with a net total', () {
      final groups = groupByDay(list);
      expect(groups, hasLength(2));
      expect(groups.first.transactions.map((t) => t.id), [3, 2]);
      expect(groups.first.netMinor, 9000 - 500);
      expect(groups.last.netMinor, -1500);
    });
  });

  group('PasswordHasher', () {
    final hasher = PasswordHasher(iterations: 1000, random: Random(42));

    test('verifies the right password and rejects others', () {
      final stored = hasher.hash('s3cret!');
      expect(stored, isNot(contains('s3cret!')));
      expect(hasher.verify('s3cret!', stored), isTrue);
      expect(hasher.verify('s3cret', stored), isFalse);
    });

    test('salts: the same password hashes differently each time', () {
      expect(hasher.hash('same'), isNot(hasher.hash('same')));
    });

    test('recognises legacy plain-text values', () {
      expect(hasher.isLegacy('password123'), isTrue);
      expect(hasher.isLegacy(hasher.hash('x')), isFalse);
      expect(hasher.verify('password123', 'password123'), isFalse);
    });

    test('matches the PBKDF2-HMAC-SHA256 reference vector (RFC 7914 §11)', () {
      // P="passwd", S="salt", c=1, dkLen=32 (first block).
      const stored = 'pbkdf2\$1\$c2FsdA==\$VawEblbjCJ/sFpHCJUS2BflBhSFt3gRl5oudV8INrLw=';
      expect(hasher.verify('passwd', stored), isTrue);
    });
  });
}
