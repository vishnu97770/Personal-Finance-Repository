import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/utils/date_utils.dart';
import '../../settings/presentation/settings_controller.dart';
import '../../transactions/domain/finance_transaction.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../domain/finance_calculator.dart';

/// Already-loaded transactions (empty while loading). Derived providers
/// use this so they stay synchronous; screens watch
/// [transactionsControllerProvider] directly for loading and error states.
final _loadedTransactionsProvider = Provider<List<FinanceTransaction>>(
  (ref) => ref.watch(transactionsControllerProvider).valueOrNull ?? const [],
);

/// Summary for any month. `.family` creates one cached provider per month.
final monthlySummaryProvider = Provider.family<MonthlySummary, DateTime>(
  (ref, month) => FinanceCalculator.summarize(ref.watch(_loadedTransactionsProvider), month),
);

final currentMonthProvider = Provider<DateTime>(
  (ref) => AppDates.monthStart(ref.watch(clockProvider)()),
);

final currentMonthSummaryProvider = Provider<MonthlySummary>(
  (ref) => ref.watch(monthlySummaryProvider(ref.watch(currentMonthProvider))),
);

final currentBudgetStatusProvider = Provider<BudgetStatus?>((ref) {
  final budget = ref.watch(settingsControllerProvider.select((s) => s.monthlyBudgetMinor));
  return FinanceCalculator.budgetStatus(
    budgetMinor: budget,
    summary: ref.watch(currentMonthSummaryProvider),
    now: ref.watch(clockProvider)(),
  );
});

final balanceProvider = Provider<int>(
  (ref) => FinanceCalculator.balance(ref.watch(_loadedTransactionsProvider)),
);

final recentTransactionsProvider = Provider<List<FinanceTransaction>>(
  (ref) => ref.watch(_loadedTransactionsProvider).take(5).toList(growable: false),
);

/// Month shown on the analytics screen.
final analyticsMonthProvider = NotifierProvider<AnalyticsMonth, DateTime>(AnalyticsMonth.new);

class AnalyticsMonth extends Notifier<DateTime> {
  @override
  DateTime build() => ref.watch(currentMonthProvider);

  bool get canGoForward => state.isBefore(ref.read(currentMonthProvider));

  void previous() => state = AppDates.addMonths(state, -1);

  void next() {
    if (canGoForward) state = AppDates.addMonths(state, 1);
  }
}

final monthlyTrendProvider = Provider.family<List<MonthTrend>, DateTime>(
  (ref, endMonth) =>
      FinanceCalculator.monthlyTrend(ref.watch(_loadedTransactionsProvider), endMonth: endMonth),
);
