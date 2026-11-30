import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/finance_transaction.dart';
import '../domain/transaction_repository.dart';

/// SQLite implementation of [TransactionRepository]. All knowledge of the
/// table layout and column names lives in this file.
class SqliteTransactionRepository implements TransactionRepository {
  const SqliteTransactionRepository(this._database);

  final AppDatabase _database;

  static const _table = 'transactions';

  @override
  Future<List<FinanceTransaction>> fetchAll(int userId) async {
    final rows = await _database.db.query(
      _table,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'date_ms DESC, id DESC',
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<FinanceTransaction> insert(int userId, FinanceTransaction t) async {
    final id = await _database.db.insert(_table, {
      if (t.id != null) 'id': t.id,
      ..._toRow(t),
      'user_id': userId,
      'created_at_ms': DateTime.now().millisecondsSinceEpoch,
    });
    return t.copyWith(id: id);
  }

  @override
  Future<void> update(int userId, FinanceTransaction t) async {
    final id = t.id;
    if (id == null) throw ArgumentError('Cannot update an unsaved transaction');
    final count = await _database.db.update(
      _table,
      _toRow(t),
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
    if (count == 0) {
      throw const AppException('This transaction no longer exists.');
    }
  }

  @override
  Future<void> delete(int userId, int id) =>
      _database.db.delete(_table, where: 'id = ? AND user_id = ?', whereArgs: [id, userId]);

  @override
  Future<void> deleteAll(int userId) =>
      _database.db.delete(_table, where: 'user_id = ?', whereArgs: [userId]);

  static Map<String, Object?> _toRow(FinanceTransaction t) => {
    'type': t.type.name,
    'amount_minor': t.amountMinor,
    'category': t.category.name,
    'note': t.note.trim(),
    'date_ms': t.date.millisecondsSinceEpoch,
  };

  static FinanceTransaction _fromRow(Map<String, Object?> row) {
    final type = TransactionType.values.byName(row['type'] as String);
    return FinanceTransaction(
      id: row['id'] as int,
      type: type,
      amountMinor: row['amount_minor'] as int,
      category: TransactionCategory.fromName(row['category'] as String, type),
      note: row['note'] as String,
      date: DateTime.fromMillisecondsSinceEpoch(row['date_ms'] as int),
    );
  }
}
