import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Centres content and caps its width so layouts stay readable on tablets
/// and in landscape, while using the full width on phones.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({super.key, required this.child, this.maxWidth = 640});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// Friendly placeholder for lists with no data, with an optional call to
/// action ("Add your first transaction").
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Smaller variant used inside dashboard cards.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.all(compact ? Gap.md : Gap.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(compact ? 14 : 22),
            decoration: BoxDecoration(
              color: colors.primaryContainer.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: compact ? 28 : 44, color: colors.primary),
          ),
          SizedBox(height: compact ? Gap.sm + 4 : Gap.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: compact ? context.textStyles.titleMedium : context.textStyles.titleLarge,
          ),
          const SizedBox(height: Gap.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.textStyles.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: compact ? Gap.md : Gap.lg),
            FilledButton.tonalIcon(
              onPressed: onAction,
              icon: const Icon(Icons.add_rounded),
              label: Text(actionLabel!),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Error placeholder with a retry button; never shows a raw exception.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Gap.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 48, color: context.colors.error),
            const SizedBox(height: Gap.md),
            Text("Couldn't load your data", style: context.textStyles.titleMedium),
            const SizedBox(height: Gap.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.textStyles.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: Gap.lg),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.sm),
      child: Row(
        children: [
          Expanded(child: Text(title, style: context.textStyles.titleMedium)),
          if (actionLabel != null) TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

/// A card with consistent padding used for every dashboard section.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding, this.onTap});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding ?? const EdgeInsets.all(Gap.md), child: child),
      ),
    );
  }
}

/// Rounded progress bar that animates whenever [value] changes.
class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 10,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(
          value: animated,
          minHeight: height,
          color: color,
          backgroundColor: color.withValues(alpha: 0.15),
        ),
      ),
    );
  }
}

/// Pulsing grey blocks shown while data loads, so the layout does not jump
/// when the real content arrives (the design doc's "shimmer placeholders").
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.itemCount = 6, this.header = true});

  final int itemCount;
  final bool header;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = context.colors.onSurface.withValues(alpha: 0.08);
    Widget block(double height, {double? width, double radius = 12}) => Container(
      height: height,
      width: width,
      decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(radius)),
    );

    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_controller),
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Gap.md),
        children: [
          if (widget.header) ...[block(150, radius: 20), const SizedBox(height: Gap.lg)],
          for (var i = 0; i < widget.itemCount; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.md),
              child: Row(
                children: [
                  block(44, width: 44, radius: 22),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        block(14, width: 140),
                        const SizedBox(height: Gap.sm),
                        block(12, width: 90),
                      ],
                    ),
                  ),
                  block(16, width: 70),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
