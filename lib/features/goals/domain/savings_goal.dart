import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/utils/date_utils.dart';

/// Icon identifiers for goals. Stored by name; the presentation layer maps
/// each one to an actual icon.
enum GoalIcon { savings, emergency, home, car, travel, education, gadget, gift }

@immutable
class SavingsGoal {
  const SavingsGoal({
    this.id,
    required this.name,
    required this.targetMinor,
    this.savedMinor = 0,
    this.deadline,
    this.icon = GoalIcon.savings,
    required this.createdAt,
  }) : assert(targetMinor > 0),
       assert(savedMinor >= 0);

  final int? id;
  final String name;
  final int targetMinor;
  final int savedMinor;
  final DateTime? deadline;
  final GoalIcon icon;
  final DateTime createdAt;

  /// 0.0–1.0, capped at 1 even if the user saved more than the target.
  double get progress => math.min(savedMinor / targetMinor, 1.0);

  int get remainingMinor => math.max(targetMinor - savedMinor, 0);

  bool get isCompleted => savedMinor >= targetMinor;

  /// Days until the deadline (negative once it has passed); `null` without
  /// a deadline.
  int? daysLeft(DateTime now) => deadline == null
      ? null
      : AppDates.dayStart(deadline!).difference(AppDates.dayStart(now)).inDays;

  bool isOverdue(DateTime now) => !isCompleted && (daysLeft(now) ?? 0) < 0;

  /// How much to save each month to reach the target by the deadline.
  ///
  /// Counts the current month as a saving month, so a deadline later this
  /// month means the whole remainder is due now. `null` when there is no
  /// deadline, the goal is complete or the deadline has passed.
  int? monthlyContributionNeeded(DateTime now) {
    final d = deadline;
    if (d == null || isCompleted || isOverdue(now)) return null;
    final months = AppDates.monthsBetween(now, d) + 1;
    return (remainingMinor / months).ceil();
  }

  SavingsGoal copyWith({
    int? id,
    String? name,
    int? targetMinor,
    int? savedMinor,
    DateTime? Function()? deadline,
    GoalIcon? icon,
  }) {
    return SavingsGoal(
      id: id ?? this.id,
      name: name ?? this.name,
      targetMinor: targetMinor ?? this.targetMinor,
      savedMinor: savedMinor ?? this.savedMinor,
      deadline: deadline != null ? deadline() : this.deadline,
      icon: icon ?? this.icon,
      createdAt: createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SavingsGoal &&
      other.id == id &&
      other.name == name &&
      other.targetMinor == targetMinor &&
      other.savedMinor == savedMinor &&
      other.deadline == deadline &&
      other.icon == icon &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, name, targetMinor, savedMinor, deadline, icon, createdAt);
}
