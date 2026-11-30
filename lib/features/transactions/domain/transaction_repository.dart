import 'finance_transaction.dart';

/// Contract for transaction persistence. Every call is scoped to a user, so
/// one account can never read or change another account's data.
abstract interface class TransactionRepository {
  /// All of the user's transactions, newest first.
  Future<List<FinanceTransaction>> fetchAll(int userId);

  /// Saves [transaction] and returns it with its database id. If
  /// [transaction] already has an id (e.g. "undo delete"), it is reused.
  Future<FinanceTransaction> insert(int userId, FinanceTransaction transaction);

  Future<void> update(int userId, FinanceTransaction transaction);

  Future<void> delete(int userId, int id);

  Future<void> deleteAll(int userId);
}
