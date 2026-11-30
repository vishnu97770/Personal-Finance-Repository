import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/utils/date_utils.dart';
import '../../transactions/domain/finance_transaction.dart';

@immutable
class CategoryTotal {
  const CategoryTotal(this.category, this.amountMinor, this.share);

  final TransactionCategory category;
  final int amountMinor;

  /// Fraction of the month's total expenses, 0.0–1.0.
  final double share;
}

/// Income and expenses for one calendar month.
@immutable
class MonthlySummary {
  const MonthlySummary({
    required this.month,
    required this.incomeMinor,
    required this.expenseMinor,
    required this.expenseByCategory,
    required this.transactionCount,
  });

  final DateTime month;
  final int incomeMinor;
  final int expenseMinor;

  /// Sorted largest first.
  final List<CategoryTotal> expenseByCategory;
  final int transactionCount;

  int get netMinor => incomeMinor - expenseMinor;
  bool get isEmpty => transactionCount == 0;

  /// Share of income left after expenses, or `null` with no income.
  double? get savingsRate => incomeMinor == 0 ? null : netMinor / incomeMinor;
}

@immutable
class MonthTrend {
  const MonthTrend(this.month, this.incomeMinor, this.expenseMinor);

  final DateTime month;
  final int incomeMinor;
  final int expenseMinor;
}

enum BudgetLevel { onTrack, warning, exceeded }

/// How the month's spending compares with the user's budget.
@immutable
class BudgetStatus {
  const BudgetStatus({required this.budgetMinor, required this.spentMinor, required this.daysLeft});

  final int budgetMinor;
  final int spentMinor;

  /// Days remaining in the month including today (0 for past months).
  final int daysLeft;

  int get remainingMinor => budgetMinor - spentMinor;
  double get usedFraction => budgetMinor == 0 ? 0 : spentMinor / budgetMinor;

  /// Spending warning threshold: 80% of the budget.
  static const warningThreshold = 0.8;

  BudgetLevel get level {
    if (spentMinor > budgetMinor) return BudgetLevel.exceeded;
    if (usedFraction >= warningThreshold) return BudgetLevel.warning;
    return BudgetLevel.onTrack;
  }

  /// How much can be spent per remaining day to stay within budget.
  int get dailyAllowanceMinor =>
      daysLeft <= 0 || remainingMinor <= 0 ? 0 : remainingMinor ~/ daysLeft;
}

/// Pure business logic: no Flutter widgets, no database. Every method is a
/// function of its inputs, which makes it straightforward to unit test.
abstract final class FinanceCalculator {
  static MonthlySummary summarize(List<FinanceTransaction> transactions, DateTime month) {
    var income = 0;
    var expense = 0;
    var count = 0;
    final byCategory = <TransactionCategory, int>{};

    for (final t in transactions) {
      if (!AppDates.isSameMonth(t.date, month)) continue;
      count++;
      if (t.isIncome) {
        income += t.amountMinor;
      } else {
        expense += t.amountMinor;
        byCategory.update(t.category, (v) => v + t.amountMinor, ifAbsent: () => t.amountMinor);
      }
    }

    final categories =
        byCategory.entries
            .map((e) => CategoryTotal(e.key, e.value, expense == 0 ? 0 : e.value / expense))
            .toList()
          ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

    return MonthlySummary(
      month: AppDates.monthStart(month),
      incomeMinor: income,
      expenseMinor: expense,
      expenseByCategory: List.unmodifiable(categories),
      transactionCount: count,
    );
  }

  /// Income and expense totals for the [months] months ending at [endMonth],
  /// oldest first, including months with no activity.
  static List<MonthTrend> monthlyTrend(
    List<FinanceTransaction> transactions, {
    required DateTime endMonth,
    int months = 6,
  }) {
    final end = AppDates.monthStart(endMonth);
    final start = AppDates.addMonths(end, -(months - 1));
    final income = List<int>.filled(months, 0);
    final expense = List<int>.filled(months, 0);

    for (final t in transactions) {
      final index = AppDates.monthsBetween(start, t.date);
      if (index < 0 || index >= months) continue;
      if (t.isIncome) {
        income[index] += t.amountMinor;
      } else {
        expense[index] += t.amountMinor;
      }
    }
    return List.generate(
      months,
      (i) => MonthTrend(AppDates.addMonths(start, i), income[i], expense[i]),
      growable: false,
    );
  }

  /// `null` when no budget is set.
  static BudgetStatus? budgetStatus({
    required int? budgetMinor,
    required MonthlySummary summary,
    required DateTime now,
  }) {
    if (budgetMinor == null || budgetMinor <= 0) return null;
    final int daysLeft;
    if (AppDates.isSameMonth(summary.month, now)) {
      daysLeft = AppDates.daysInMonth(now) - now.day + 1;
    } else {
      daysLeft = summary.month.isAfter(now) ? AppDates.daysInMonth(summary.month) : 0;
    }
    return BudgetStatus(
      budgetMinor: budgetMinor,
      spentMinor: summary.expenseMinor,
      daysLeft: daysLeft,
    );
  }

  /// Average spend per day: for the current month, over the days elapsed so
  /// far; for past months, over the whole month.
  static int averageDailySpend(MonthlySummary summary, DateTime now) {
    final days = AppDates.isSameMonth(summary.month, now)
        ? now.day
        : AppDates.daysInMonth(summary.month);
    return summary.expenseMinor ~/ math.max(days, 1);
  }

  /// Net balance across all time.
  static int balance(List<FinanceTransaction> transactions) =>
      transactions.fold(0, (sum, t) => sum + t.signedAmountMinor);
}
