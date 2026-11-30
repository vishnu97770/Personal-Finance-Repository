import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/sqlite_transaction_repository.dart';
import '../domain/finance_transaction.dart';
import '../domain/transaction_repository.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => SqliteTransactionRepository(ref.watch(appDatabaseProvider)),
);

/// The signed-in user's transactions, newest first.
///
/// This is the single source of truth for transaction data. The dashboard,
/// analytics and list screens all derive from it, so a change made anywhere
/// shows up everywhere immediately.
final transactionsControllerProvider =
    AsyncNotifierProvider<TransactionsController, List<FinanceTransaction>>(
      TransactionsController.new,
    );

class TransactionsController extends AsyncNotifier<List<FinanceTransaction>> {
  TransactionRepository get _repository => ref.read(transactionRepositoryProvider);

  int get _userId {
    final id = ref.read(currentUserIdProvider);
    if (id == null) throw StateError('No signed-in user');
    return id;
  }

  @override
  Future<List<FinanceTransaction>> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return const [];
    return ref.watch(transactionRepositoryProvider).fetchAll(userId);
  }

  // Each mutation writes to the database first. Only when that succeeds is
  // the in-memory list updated, so the UI never shows unsaved data, and a
  // failure leaves the state untouched for the caller to report.

  Future<FinanceTransaction> add(FinanceTransaction transaction) async {
    final saved = await _repository.insert(_userId, transaction);
    _setSorted([..._current, saved]);
    return saved;
  }

  Future<void> edit(FinanceTransaction transaction) async {
    await _repository.update(_userId, transaction);
    _setSorted([for (final t in _current) t.id == transaction.id ? transaction : t]);
  }

  /// Deletes optimistically: the item disappears from the UI immediately
  /// (required by swipe-to-dismiss), and is put back if the database write
  /// fails. Returns the deleted transaction so the UI can offer "Undo".
  Future<FinanceTransaction?> remove(int id) async {
    final before = _current;
    final existing = before.where((t) => t.id == id).firstOrNull;
    if (existing == null) return null;
    state = AsyncData(List.unmodifiable(before.where((t) => t.id != id)));
    try {
      await _repository.delete(_userId, id);
    } catch (_) {
      state = AsyncData(before);
      rethrow;
    }
    return existing;
  }

  /// Re-inserts a deleted transaction with its original id.
  Future<void> restore(FinanceTransaction transaction) => add(transaction);

  Future<void> removeAll() async {
    await _repository.deleteAll(_userId);
    state = const AsyncData([]);
  }

  List<FinanceTransaction> get _current => state.valueOrNull ?? const [];

  void _setSorted(List<FinanceTransaction> list) {
    list.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : (b.id ?? 0).compareTo(a.id ?? 0);
    });
    state = AsyncData(List.unmodifiable(list));
  }
}
