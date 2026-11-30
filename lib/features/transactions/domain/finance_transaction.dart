import 'package:flutter/foundation.dart';

enum TransactionType { income, expense }

/// Categories are a closed set (an enum) so they can be type-checked,
/// grouped and given consistent icons/colours. They are persisted by
/// [name], so labels can change without a database migration.
enum TransactionCategory {
  // Expense categories
  food('Food & Dining', TransactionType.expense),
  groceries('Groceries', TransactionType.expense),
  transport('Transport', TransactionType.expense),
  shopping('Shopping', TransactionType.expense),
  housing('Rent & Housing', TransactionType.expense),
  bills('Bills & Utilities', TransactionType.expense),
  health('Health', TransactionType.expense),
  entertainment('Entertainment', TransactionType.expense),
  education('Education', TransactionType.expense),
  other('Other', TransactionType.expense),

  // Income categories
  salary('Salary', TransactionType.income),
  bonus('Bonus', TransactionType.income),
  freelance('Freelance', TransactionType.income),
  investment('Investments', TransactionType.income),
  gift('Gifts', TransactionType.income),
  otherIncome('Other income', TransactionType.income);

  const TransactionCategory(this.label, this.type);

  final String label;
  final TransactionType type;

  static List<TransactionCategory> forType(TransactionType type) =>
      values.where((c) => c.type == type).toList(growable: false);

  /// Unknown names (e.g. data from a newer app version) fall back to "Other"
  /// instead of crashing.
  static TransactionCategory fromName(String name, TransactionType type) {
    for (final c in values) {
      if (c.name == name && c.type == type) return c;
    }
    return type == TransactionType.income ? otherIncome : other;
  }
}

/// A single income or expense entry.
///
/// Named `FinanceTransaction` to avoid clashing with sqflite's `Transaction`.
@immutable
class FinanceTransaction {
  FinanceTransaction({
    this.id,
    required this.type,
    required this.amountMinor,
    required this.category,
    required this.date,
    this.note = '',
  }) : assert(amountMinor > 0, 'Amounts are stored as positive values'),
       assert(category.type == type, 'Category must match the type');

  /// `null` until the transaction has been saved.
  final int? id;
  final TransactionType type;

  /// Always positive, in minor units (cents/paise). [type] gives the sign.
  final int amountMinor;
  final TransactionCategory category;
  final DateTime date;
  final String note;

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;

  /// Positive for income, negative for expenses.
  int get signedAmountMinor => isIncome ? amountMinor : -amountMinor;

  /// The note if there is one, otherwise the category label.
  String get title => note.trim().isNotEmpty ? note.trim() : category.label;

  FinanceTransaction copyWith({
    int? id,
    TransactionType? type,
    int? amountMinor,
    TransactionCategory? category,
    DateTime? date,
    String? note,
  }) {
    return FinanceTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amountMinor: amountMinor ?? this.amountMinor,
      category: category ?? this.category,
      date: date ?? this.date,
      note: note ?? this.note,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FinanceTransaction &&
      other.id == id &&
      other.type == type &&
      other.amountMinor == amountMinor &&
      other.category == category &&
      other.date == date &&
      other.note == note;

  @override
  int get hashCode => Object.hash(id, type, amountMinor, category, date, note);

  @override
  String toString() =>
      'FinanceTransaction(id: $id, ${type.name}, $amountMinor, ${category.name}, $date)';
}
