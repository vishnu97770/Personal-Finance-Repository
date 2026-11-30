import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../settings/presentation/settings_controller.dart';
import '../../../transactions/presentation/widgets/category_style.dart';
import '../../domain/finance_calculator.dart';
import 'donut_chart.dart';

/// Donut + legend for a month's spending by category.
class SpendingDonut extends ConsumerWidget {
  const SpendingDonut({super.key, required this.summary, this.maxLegendItems = 4});

  final MonthlySummary summary;
  final int maxLegendItems;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formatter = ref.watch(currencyFormatterProvider);
    final categories = summary.expenseByCategory;
    final shown = categories.take(maxLegendItems).toList();
    final hiddenTotal = categories.skip(maxLegendItems).fold<int>(0, (s, c) => s + c.amountMinor);

    return LayoutBuilder(
      builder: (context, constraints) {
        final chartSize = (constraints.maxWidth * 0.4).clamp(110.0, 180.0);
        return Row(
          children: [
            SizedBox(
              width: chartSize,
              child: DonutChart(
                semanticsLabel:
                    'Spending by category: ${categories.map((c) => '${c.category.label} ${(c.share * 100).round()}%').join(', ')}',
                segments: [
                  for (final c in categories)
                    DonutSegment(value: c.amountMinor.toDouble(), color: c.category.color),
                ],
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Spent', style: context.textStyles.labelSmall),
                    FittedBox(
                      child: Text(
                        formatter.compact(summary.expenseMinor),
                        style: context.textStyles.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: Gap.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final c in shown)
                    _LegendRow(
                      color: c.category.color,
                      label: c.category.label,
                      value: '${(c.share * 100).round()}%',
                    ),
                  if (hiddenTotal > 0)
                    _LegendRow(
                      color: context.colors.outline,
                      label: '${categories.length - shown.length} more',
                      value: '${(hiddenTotal / summary.expenseMinor * 100).round()}%',
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.color, required this.label, required this.value});

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: Gap.sm),
          Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Text(value, style: context.textStyles.labelLarge),
        ],
      ),
    );
  }
}

/// Full per-category list with amount, share and a proportional bar.
class CategoryBreakdownList extends ConsumerWidget {
  const CategoryBreakdownList({super.key, required this.categories});

  final List<CategoryTotal> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formatter = ref.watch(currencyFormatterProvider);
    final top = categories.isEmpty ? 1 : categories.first.amountMinor;
    return Column(
      children: [
        for (final c in categories)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.sm),
            child: Row(
              children: [
                CategoryAvatar(category: c.category, size: 38),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(c.category.label, style: context.textStyles.titleSmall),
                          ),
                          Text(
                            formatter.format(c.amountMinor),
                            style: context.textStyles.titleSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: AnimatedProgressBar(
                              // Relative to the largest category, so the
                              // biggest bar is full width and the rest compare.
                              value: c.amountMinor / top,
                              color: c.category.color,
                              height: 6,
                            ),
                          ),
                          const SizedBox(width: Gap.sm),
                          SizedBox(
                            width: 36,
                            child: Text(
                              '${(c.share * 100).round()}%',
                              textAlign: TextAlign.end,
                              style: context.textStyles.labelSmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
