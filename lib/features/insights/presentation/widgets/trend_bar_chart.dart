import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/utils/date_utils.dart';
import '../../domain/finance_calculator.dart';

/// Grouped bar chart of income vs expenses per month, with a scaled axis.
class TrendBarChart extends StatelessWidget {
  const TrendBarChart({
    super.key,
    required this.trend,
    required this.incomeColor,
    required this.expenseColor,
    required this.formatAxis,
    this.height = 200,
  });

  final List<MonthTrend> trend;
  final Color incomeColor;
  final Color expenseColor;

  /// Formats axis labels, e.g. compact currency ("₹12K").
  final String Function(int minor) formatAxis;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: 'Income and expenses for the last ${trend.length} months',
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(
            Object.hashAll(trend.map((t) => Object.hash(t.incomeMinor, t.expenseMinor))),
          ),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) => CustomPaint(
            painter: _TrendPainter(
              trend: trend,
              progress: progress,
              incomeColor: incomeColor,
              expenseColor: expenseColor,
              gridColor: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
              labelStyle: theme.textTheme.labelSmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              formatAxis: formatAxis,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.trend,
    required this.progress,
    required this.incomeColor,
    required this.expenseColor,
    required this.gridColor,
    required this.labelStyle,
    required this.formatAxis,
  });

  final List<MonthTrend> trend;
  final double progress;
  final Color incomeColor;
  final Color expenseColor;
  final Color gridColor;
  final TextStyle labelStyle;
  final String Function(int) formatAxis;

  static const _gridLines = 3;
  static const _bottomLabelHeight = 22.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (trend.isEmpty) return;
    final maxValue = trend.fold<int>(
      0,
      (m, t) => math.max(m, math.max(t.incomeMinor, t.expenseMinor)),
    );
    final niceMax = _niceCeiling(math.max(maxValue, 1));

    // Measure the widest axis label so the plot area starts after it.
    final axisLabels = [
      for (var i = 0; i <= _gridLines; i++) _text(formatAxis(niceMax * i ~/ _gridLines)),
    ];
    final leftPad = axisLabels.map((l) => l.width).reduce(math.max) + 8;
    final chartHeight = size.height - _bottomLabelHeight;
    final chartWidth = size.width - leftPad;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= _gridLines; i++) {
      final y = chartHeight - chartHeight * i / _gridLines;
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), gridPaint);
      final label = axisLabels[i];
      label.paint(canvas, Offset(0, y - label.height / 2));
    }

    final slot = chartWidth / trend.length;
    final barWidth = math.min(slot * 0.28, 16.0);
    for (var i = 0; i < trend.length; i++) {
      final t = trend[i];
      final centerX = leftPad + slot * i + slot / 2;
      _bar(
        canvas,
        centerX - barWidth - 1,
        barWidth,
        t.incomeMinor,
        niceMax,
        chartHeight,
        incomeColor,
      );
      _bar(canvas, centerX + 1, barWidth, t.expenseMinor, niceMax, chartHeight, expenseColor);

      final month = _text(AppDates.shortMonth(t.month));
      month
        ..paint(canvas, Offset(centerX - month.width / 2, chartHeight + 6))
        ..dispose();
    }
    for (final label in axisLabels) {
      label.dispose();
    }
  }

  void _bar(
    Canvas canvas,
    double left,
    double width,
    int value,
    int max,
    double chartHeight,
    Color color,
  ) {
    if (value <= 0) return;
    final h = math.max(chartHeight * (value / max) * progress, 2.0);
    final rect = RRect.fromRectAndCorners(
      Rect.fromLTWH(left, chartHeight - h, width, h),
      topLeft: const Radius.circular(4),
      topRight: const Radius.circular(4),
    );
    canvas.drawRRect(rect, Paint()..color = color);
  }

  TextPainter _text(String s) => TextPainter(
    text: TextSpan(text: s, style: labelStyle),
    textDirection: TextDirection.ltr,
  )..layout();

  /// Rounds the axis maximum up to a "nice" number (1, 2, 2.5 or 5 × 10ⁿ)
  /// so grid labels are readable.
  static int _niceCeiling(int value) {
    final exponent = (math.log(value) / math.ln10).floor();
    final magnitude = math.pow(10, exponent).toDouble();
    for (final step in const [1.0, 1.5, 2.0, 2.5, 3.0, 5.0, 7.5, 10.0]) {
      if (step * magnitude >= value) return (step * magnitude).ceil();
    }
    return (10 * magnitude).ceil();
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.progress != progress ||
      old.trend != trend ||
      old.incomeColor != incomeColor ||
      old.expenseColor != expenseColor ||
      old.labelStyle != labelStyle;
}
