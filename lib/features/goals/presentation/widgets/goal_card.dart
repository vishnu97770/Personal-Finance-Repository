import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../settings/domain/app_settings.dart';
import '../../../settings/presentation/settings_controller.dart';
import '../../domain/savings_goal.dart';

extension GoalIconStyle on GoalIcon {
  IconData get icon => switch (this) {
    GoalIcon.savings => Icons.savings_rounded,
    GoalIcon.emergency => Icons.health_and_safety_rounded,
    GoalIcon.home => Icons.home_rounded,
    GoalIcon.car => Icons.directions_car_rounded,
    GoalIcon.travel => Icons.flight_takeoff_rounded,
    GoalIcon.education => Icons.school_rounded,
    GoalIcon.gadget => Icons.devices_rounded,
    GoalIcon.gift => Icons.card_giftcard_rounded,
  };

  String get label => switch (this) {
    GoalIcon.savings => 'Savings',
    GoalIcon.emergency => 'Emergency fund',
    GoalIcon.home => 'Home',
    GoalIcon.car => 'Vehicle',
    GoalIcon.travel => 'Travel',
    GoalIcon.education => 'Education',
    GoalIcon.gadget => 'Gadget',
    GoalIcon.gift => 'Gift',
  };
}

class GoalCard extends ConsumerWidget {
  const GoalCard({super.key, required this.goal, this.onTap, this.compact = false});

  final SavingsGoal goal;
  final VoidCallback? onTap;

  /// Dashboard variant without the deadline details.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formatter = ref.watch(currencyFormatterProvider);
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final done = goal.isCompleted;
    final accent = done ? context.financeColors.income : colors.primary;

    return SurfaceCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(done ? Icons.check_circle_rounded : goal.icon.icon, color: accent),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      style: context.textStyles.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatter.format(goal.savedMinor)} of ${formatter.format(goal.targetMinor)}',
                      style: context.textStyles.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Text(
                '${(goal.progress * 100).floor()}%',
                style: context.textStyles.titleMedium?.copyWith(color: accent),
              ),
            ],
          ),
          const SizedBox(height: Gap.md),
          AnimatedProgressBar(value: goal.progress, color: accent),
          if (!compact) ...[
            const SizedBox(height: Gap.sm + 4),
            _GoalStatusLine(goal: goal, now: now, formatter: formatter),
          ],
        ],
      ),
    );
  }
}

class _GoalStatusLine extends StatelessWidget {
  const _GoalStatusLine({required this.goal, required this.now, required this.formatter});

  final SavingsGoal goal;
  final DateTime now;
  final CurrencyFormatter formatter;

  @override
  Widget build(BuildContext context) {
    final muted = context.textStyles.bodySmall?.copyWith(color: context.colors.onSurfaceVariant);
    final String text;
    Color? color;

    if (goal.isCompleted) {
      text = 'Goal reached. Well done!';
      color = context.financeColors.income;
    } else if (goal.deadline == null) {
      text = '${formatter.format(goal.remainingMinor)} to go';
    } else if (goal.isOverdue(now)) {
      text =
          'Deadline passed on ${AppDates.fullDate(goal.deadline!)} · '
          '${formatter.format(goal.remainingMinor)} to go';
      color = context.financeColors.warning;
    } else {
      final days = goal.daysLeft(now)!;
      final perMonth = goal.monthlyContributionNeeded(now)!;
      text =
          '${days == 0 ? 'Due today' : '$days days left'} · '
          'save ${formatter.format(perMonth)}/month to stay on track';
    }
    return Text(text, style: color == null ? muted : muted?.copyWith(color: color));
  }
}
