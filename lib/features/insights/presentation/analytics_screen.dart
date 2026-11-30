import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../settings/presentation/settings_controller.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../domain/finance_calculator.dart';
import 'insights_providers.dart';
import 'widgets/category_breakdown.dart';
import 'widgets/trend_bar_chart.dart';

/// Month-by-month analytics: summary figures, category breakdown and a
/// six-month income vs expense trend.
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(transactionsControllerProvider);
    final month = ref.watch(analyticsMonthProvider);
    final monthController = ref.read(analyticsMonthProvider.notifier);
    ref.watch(currentMonthProvider); // Rebuild the forward button at month end.

    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: async.when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorView(
          message: userFriendlyMessage(e),
          onRetry: () => ref.invalidate(transactionsControllerProvider),
        ),
        data: (_) {
          final summary = ref.watch(monthlySummaryProvider(month));
          return ResponsiveCenter(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.xl),
              children: [
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Previous month',
                      onPressed: monthController.previous,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        AppDates.monthLabel(month),
                        textAlign: TextAlign.center,
                        style: context.textStyles.titleMedium,
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Next month',
                      onPressed: monthController.canGoForward ? monthController.next : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.md),
                _SummaryGrid(summary: summary),
                const SizedBox(height: Gap.lg),
                const SectionHeader(title: 'Where your money went'),
                SurfaceCard(
                  child: summary.expenseByCategory.isEmpty
                      ? const EmptyState(
                          compact: true,
                          icon: Icons.pie_chart_outline_rounded,
                          title: 'No expenses',
                          message: 'There are no expenses recorded for this month.',
                        )
                      : Column(
                          children: [
                            SpendingDonut(summary: summary),
                            const Divider(height: Gap.xl),
                            CategoryBreakdownList(categories: summary.expenseByCategory),
                          ],
                        ),
                ),
                const SizedBox(height: Gap.lg),
                const SectionHeader(title: 'Last 6 months'),
                _TrendCard(endMonth: month),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SummaryGrid extends ConsumerWidget {
  const _SummaryGrid({required this.summary});

  final MonthlySummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(currencyFormatterProvider);
    final now = ref.watch(clockProvider)();
    final fc = context.financeColors;
    final rate = summary.savingsRate;

    final tiles = [
      _StatTile(label: 'Income', value: f.format(summary.incomeMinor), color: fc.income),
      _StatTile(label: 'Expenses', value: f.format(summary.expenseMinor), color: fc.expense),
      _StatTile(
        label: 'Net savings',
        value: f.signed(summary.netMinor),
        color: summary.netMinor >= 0 ? fc.income : fc.expense,
      ),
      _StatTile(label: 'Savings rate', value: rate == null ? '—' : '${(rate * 100).round()}%'),
      _StatTile(
        label: 'Avg. daily spend',
        value: f.format(FinanceCalculator.averageDailySpend(summary, now)),
      ),
      _StatTile(label: 'Transactions', value: '${summary.transactionCount}'),
    ];

    // Two columns on phones, three on wider screens.
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 520 ? 3 : 2;
        final width = (constraints.maxWidth - Gap.sm * (columns - 1)) / columns;
        return Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [for (final t in tiles) SizedBox(width: width, child: t)],
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: context.textStyles.labelMedium?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: Gap.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: context.textStyles.titleMedium?.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

class _TrendCard extends ConsumerWidget {
  const _TrendCard({required this.endMonth});

  final DateTime endMonth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trend = ref.watch(monthlyTrendProvider(endMonth));
    final f = ref.watch(currencyFormatterProvider);
    final fc = context.financeColors;
    final hasData = trend.any((t) => t.incomeMinor > 0 || t.expenseMinor > 0);

    return SurfaceCard(
      child: hasData
          ? Column(
              children: [
                TrendBarChart(
                  trend: trend,
                  incomeColor: fc.income,
                  expenseColor: fc.expense,
                  formatAxis: f.compact,
                ),
                const SizedBox(height: Gap.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _Legend(color: fc.income, label: 'Income'),
                    const SizedBox(width: Gap.lg),
                    _Legend(color: fc.expense, label: 'Expenses'),
                  ],
                ),
              ],
            )
          : const Padding(
              padding: EdgeInsets.symmetric(vertical: Gap.md),
              child: Text('Not enough history yet. Your monthly trend will appear here.'),
            ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      ),
      const SizedBox(width: 6),
      Text(label, style: context.textStyles.labelMedium),
    ],
  );
}
