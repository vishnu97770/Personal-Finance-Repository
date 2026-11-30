import 'dart:math' as math;

import 'package:flutter/material.dart';

class DonutSegment {
  const DonutSegment({required this.value, required this.color});
  final double value;
  final Color color;
}

/// Animated donut chart drawn with a [CustomPainter]: no chart package
/// needed. The segments sweep in clockwise when the data changes.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.segments,
    this.center,
    this.thickness = 18,
    this.semanticsLabel,
  });

  final List<DonutSegment> segments;
  final Widget? center;
  final double thickness;

  /// Screen-reader description, since the drawing itself is not readable.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final track = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.07);
    return Semantics(
      label: semanticsLabel,
      child: AspectRatio(
        aspectRatio: 1,
        child: TweenAnimationBuilder<double>(
          // Keyed by the data so a new data set replays the animation.
          key: ValueKey(Object.hashAll(segments.map((s) => s.value))),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, progress, child) => CustomPaint(
            painter: _DonutPainter(
              segments: segments,
              progress: progress,
              thickness: thickness,
              trackColor: track,
            ),
            child: child,
          ),
          child: Center(child: center),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.segments,
    required this.progress,
    required this.thickness,
    required this.trackColor,
  });

  final List<DonutSegment> segments;
  final double progress;
  final double thickness;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (math.min(size.width, size.height) - thickness) / 2;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = trackColor);

    final total = segments.fold<double>(0, (sum, s) => sum + s.value);
    if (total <= 0) return;

    // A small gap between segments improves legibility when there are many.
    final gap = segments.length > 1 ? 0.025 : 0.0;
    var start = -math.pi / 2;
    final available = math.pi * 2 * progress;
    for (final s in segments) {
      final sweep = s.value / total * available;
      if (sweep > gap) {
        canvas.drawArc(rect, start + gap / 2, sweep - gap, false, paint..color = s.color);
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress ||
      old.segments != segments ||
      old.trackColor != trackColor ||
      old.thickness != thickness;
}
