import 'finance_transaction.dart';

/// Pure filtering logic for the transactions list, kept out of the widget so
/// it can be unit tested.
List<FinanceTransaction> filterTransactions(
  List<FinanceTransaction> transactions, {
  TransactionType? type,
  String query = '',
}) {
  final q = query.trim().toLowerCase();
  return transactions
      .where((t) {
        if (type != null && t.type != type) return false;
        if (q.isEmpty) return true;
        return t.note.toLowerCase().contains(q) || t.category.label.toLowerCase().contains(q);
      })
      .toList(growable: false);
}

/// One day's section in the transactions list.
class DayGroup {
  const DayGroup(this.day, this.transactions);

  final DateTime day;
  final List<FinanceTransaction> transactions;

  int get netMinor => transactions.fold(0, (sum, t) => sum + t.signedAmountMinor);
}

/// Groups transactions (already sorted newest first) by calendar day.
List<DayGroup> groupByDay(List<FinanceTransaction> transactions) {
  final groups = <DayGroup>[];
  for (final t in transactions) {
    final day = DateTime(t.date.year, t.date.month, t.date.day);
    if (groups.isNotEmpty && groups.last.day == day) {
      groups.last.transactions.add(t);
    } else {
      groups.add(DayGroup(day, [t]));
    }
  }
  return groups;
}
