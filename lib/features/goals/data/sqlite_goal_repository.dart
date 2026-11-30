import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/goal_repository.dart';
import '../domain/savings_goal.dart';

class SqliteGoalRepository implements GoalRepository {
  const SqliteGoalRepository(this._database);

  final AppDatabase _database;

  static const _table = 'goals';

  @override
  Future<List<SavingsGoal>> fetchAll(int userId) async {
    final rows = await _database.db.query(
      _table,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: '(saved_minor >= target_minor) ASC, created_at_ms ASC',
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<SavingsGoal> insert(int userId, SavingsGoal goal) async {
    final id = await _database.db.insert(_table, {
      ..._toRow(goal),
      'user_id': userId,
      'created_at_ms': goal.createdAt.millisecondsSinceEpoch,
    });
    return goal.copyWith(id: id);
  }

  @override
  Future<void> update(int userId, SavingsGoal goal) async {
    final id = goal.id;
    if (id == null) throw ArgumentError('Cannot update an unsaved goal');
    final count = await _database.db.update(
      _table,
      _toRow(goal),
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
    if (count == 0) throw const AppException('This goal no longer exists.');
  }

  @override
  Future<void> delete(int userId, int id) =>
      _database.db.delete(_table, where: 'id = ? AND user_id = ?', whereArgs: [id, userId]);

  static Map<String, Object?> _toRow(SavingsGoal g) => {
    'name': g.name.trim(),
    'target_minor': g.targetMinor,
    'saved_minor': g.savedMinor,
    'deadline_ms': g.deadline?.millisecondsSinceEpoch,
    'icon': g.icon.name,
  };

  static SavingsGoal _fromRow(Map<String, Object?> row) {
    final deadlineMs = row['deadline_ms'] as int?;
    return SavingsGoal(
      id: row['id'] as int,
      name: row['name'] as String,
      targetMinor: row['target_minor'] as int,
      savedMinor: row['saved_minor'] as int,
      deadline: deadlineMs == null ? null : DateTime.fromMillisecondsSinceEpoch(deadlineMs),
      icon: GoalIcon.values.asNameMap()[row['icon']] ?? GoalIcon.savings,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at_ms'] as int),
    );
  }
}
