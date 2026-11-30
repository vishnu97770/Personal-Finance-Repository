import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/providers.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/sqlite_goal_repository.dart';
import '../domain/goal_repository.dart';
import '../domain/savings_goal.dart';

final goalRepositoryProvider = Provider<GoalRepository>(
  (ref) => SqliteGoalRepository(ref.watch(appDatabaseProvider)),
);

final goalsControllerProvider = AsyncNotifierProvider<GoalsController, List<SavingsGoal>>(
  GoalsController.new,
);

class GoalsController extends AsyncNotifier<List<SavingsGoal>> {
  GoalRepository get _repository => ref.read(goalRepositoryProvider);

  int get _userId {
    final id = ref.read(currentUserIdProvider);
    if (id == null) throw StateError('No signed-in user');
    return id;
  }

  @override
  Future<List<SavingsGoal>> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return const [];
    return ref.watch(goalRepositoryProvider).fetchAll(userId);
  }

  Future<void> add(SavingsGoal goal) async {
    final saved = await _repository.insert(_userId, goal);
    _set([..._current, saved]);
  }

  Future<void> edit(SavingsGoal goal) async {
    await _repository.update(_userId, goal);
    _set([for (final g in _current) g.id == goal.id ? goal : g]);
  }

  /// Adds money to a goal (or withdraws it when [deltaMinor] is negative).
  Future<SavingsGoal> contribute(SavingsGoal goal, int deltaMinor) async {
    if (deltaMinor < 0 && -deltaMinor > goal.savedMinor) {
      throw const AppException("You can't withdraw more than you've saved.");
    }
    final updated = goal.copyWith(savedMinor: math.max(goal.savedMinor + deltaMinor, 0));
    await edit(updated);
    return updated;
  }

  Future<void> remove(int id) async {
    await _repository.delete(_userId, id);
    _set(_current.where((g) => g.id != id).toList());
  }

  List<SavingsGoal> get _current => state.valueOrNull ?? const [];

  void _set(List<SavingsGoal> goals) {
    goals.sort((a, b) {
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      return a.createdAt.compareTo(b.createdAt);
    });
    state = AsyncData(List.unmodifiable(goals));
  }
}
