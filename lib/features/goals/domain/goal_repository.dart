import 'savings_goal.dart';

abstract interface class GoalRepository {
  /// Unfinished goals first, then by creation date.
  Future<List<SavingsGoal>> fetchAll(int userId);
  Future<SavingsGoal> insert(int userId, SavingsGoal goal);
  Future<void> update(int userId, SavingsGoal goal);
  Future<void> delete(int userId, int id);
}
