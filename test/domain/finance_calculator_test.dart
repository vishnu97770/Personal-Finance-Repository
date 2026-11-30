import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance/features/insights/domain/finance_calculator.dart';
import 'package:personal_finance/features/transactions/domain/finance_transaction.dart';

FinanceTransaction expense(int minor, TransactionCategory c, DateTime date) =>
    FinanceTransaction(type: TransactionType.expense, amountMinor: minor, category: c, date: date);

FinanceTransaction income(int minor, DateTime date) => FinanceTransaction(
  type: TransactionType.income,
  amountMinor: minor,
  category: TransactionCategory.salary,
  date: date,
);

void main() {
  final nov = DateTime(2026, 11);
  final transactions = [
    income(5000000, DateTime(2026, 11, 1)),
    expense(30000, TransactionCategory.food, DateTime(2026, 11, 3)),
    expense(20000, TransactionCategory.food, DateTime(2026, 11, 4)),
    expense(150000, TransactionCategory.housing, DateTime(2026, 11, 5)),
    // Last day of October, late at night: must not leak into November.
    expense(99900, TransactionCategory.shopping, DateTime(2026, 10, 31, 23, 59)),
    income(100000, DateTime(2026, 9, 10)),
  ];

  group('summarize', () {
    test('totals only the requested month', () {
      final s = FinanceCalculator.summarize(transactions, nov);
      expect(s.incomeMinor, 5000000);
      expect(s.expenseMinor, 200000);
      expect(s.netMinor, 4800000);
      expect(s.transactionCount, 4);
    });

    test('groups expenses by category, largest first, with shares', () {
      final s = FinanceCalculator.summarize(transactions, nov);
      expect(s.expenseByCategory.map((c) => c.category), [
        TransactionCategory.housing,
        TransactionCategory.food,
      ]);
      expect(s.expenseByCategory.first.amountMinor, 150000);
      expect(s.expenseByCategory.first.share, closeTo(0.75, 1e-9));
      expect(s.expenseByCategory.last.share, closeTo(0.25, 1e-9));
    });

    test('savings rate is null without income', () {
      final s = FinanceCalculator.summarize(transactions, DateTime(2026, 10));
      expect(s.incomeMinor, 0);
      expect(s.savingsRate, isNull);
      expect(FinanceCalculator.summarize(transactions, nov).savingsRate, closeTo(0.96, 1e-9));
    });

    test('empty month', () {
      final s = FinanceCalculator.summarize(transactions, DateTime(2025, 1));
      expect(s.isEmpty, isTrue);
      expect(s.expenseByCategory, isEmpty);
    });
  });

  test('monthlyTrend returns every month oldest first, including empty ones', () {
    final trend = FinanceCalculator.monthlyTrend(transactions, endMonth: nov, months: 4);
    expect(trend.map((t) => t.month.month), [8, 9, 10, 11]);
    expect(trend.map((t) => t.incomeMinor), [0, 100000, 0, 5000000]);
    expect(trend.map((t) => t.expenseMinor), [0, 0, 99900, 200000]);
  });

  test('monthlyTrend crosses year boundaries', () {
    final trend = FinanceCalculator.monthlyTrend(
      [expense(100, TransactionCategory.food, DateTime(2025, 12, 31))],
      endMonth: DateTime(2026, 2),
      months: 3,
    );
    expect(trend.map((t) => (t.month.year, t.month.month)), [(2025, 12), (2026, 1), (2026, 2)]);
    expect(trend.first.expenseMinor, 100);
  });

  group('budgetStatus', () {
    final now = DateTime(2026, 11, 21);
    MonthlySummary spent(int minor) => FinanceCalculator.summarize(
      minor == 0 ? [] : [expense(minor, TransactionCategory.food, now)],
      nov,
    );

    test('is null without a budget', () {
      expect(
        FinanceCalculator.budgetStatus(budgetMinor: null, summary: spent(100), now: now),
        isNull,
      );
    });

    test('on track: remaining and daily allowance for the rest of the month', () {
      final s = FinanceCalculator.budgetStatus(
        budgetMinor: 100000,
        summary: spent(40000),
        now: now,
      )!;
      expect(s.level, BudgetLevel.onTrack);
      expect(s.remainingMinor, 60000);
      expect(s.daysLeft, 10); // 21st..30th November inclusive
      expect(s.dailyAllowanceMinor, 6000);
    });

    test('warning at 80%, exceeded above 100%', () {
      expect(
        FinanceCalculator.budgetStatus(budgetMinor: 100000, summary: spent(80000), now: now)!.level,
        BudgetLevel.warning,
      );
      final over = FinanceCalculator.budgetStatus(
        budgetMinor: 100000,
        summary: spent(120000),
        now: now,
      )!;
      expect(over.level, BudgetLevel.exceeded);
      expect(over.remainingMinor, -20000);
      expect(over.dailyAllowanceMinor, 0);
    });
  });

  test('averageDailySpend uses elapsed days for the current month', () {
    final s = FinanceCalculator.summarize(transactions, nov); // 200000 spent
    expect(FinanceCalculator.averageDailySpend(s, DateTime(2026, 11, 10)), 20000);
    // Past month: divide by all 30 days of November.
    expect(FinanceCalculator.averageDailySpend(s, DateTime(2026, 12, 5)), 6666);
  });

  test('balance sums income minus expenses across all time', () {
    expect(FinanceCalculator.balance(transactions), 5000000 + 100000 - 200000 - 99900);
  });
}
