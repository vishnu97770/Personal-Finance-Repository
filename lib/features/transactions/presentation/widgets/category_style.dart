import 'package:flutter/material.dart';

import '../../domain/finance_transaction.dart';

/// Visual identity of each category. Kept in the presentation layer so the
/// domain enum stays free of Flutter UI types.
extension CategoryStyle on TransactionCategory {
  IconData get icon => switch (this) {
    TransactionCategory.food => Icons.restaurant_rounded,
    TransactionCategory.groceries => Icons.local_grocery_store_rounded,
    TransactionCategory.transport => Icons.directions_car_rounded,
    TransactionCategory.shopping => Icons.shopping_bag_rounded,
    TransactionCategory.housing => Icons.home_rounded,
    TransactionCategory.bills => Icons.receipt_long_rounded,
    TransactionCategory.health => Icons.favorite_rounded,
    TransactionCategory.entertainment => Icons.movie_rounded,
    TransactionCategory.education => Icons.school_rounded,
    TransactionCategory.other => Icons.more_horiz_rounded,
    TransactionCategory.salary => Icons.work_rounded,
    TransactionCategory.bonus => Icons.emoji_events_rounded,
    TransactionCategory.freelance => Icons.laptop_mac_rounded,
    TransactionCategory.investment => Icons.trending_up_rounded,
    TransactionCategory.gift => Icons.card_giftcard_rounded,
    TransactionCategory.otherIncome => Icons.payments_rounded,
  };

  Color get color => switch (this) {
    TransactionCategory.food => const Color(0xFFF97316),
    TransactionCategory.groceries => const Color(0xFF84CC16),
    TransactionCategory.transport => const Color(0xFF0EA5E9),
    TransactionCategory.shopping => const Color(0xFFEC4899),
    TransactionCategory.housing => const Color(0xFF8B5CF6),
    TransactionCategory.bills => const Color(0xFFEAB308),
    TransactionCategory.health => const Color(0xFFEF4444),
    TransactionCategory.entertainment => const Color(0xFF6366F1),
    TransactionCategory.education => const Color(0xFF14B8A6),
    TransactionCategory.other => const Color(0xFF94A3B8),
    TransactionCategory.salary => const Color(0xFF16A34A),
    TransactionCategory.bonus => const Color(0xFF22C55E),
    TransactionCategory.freelance => const Color(0xFF10B981),
    TransactionCategory.investment => const Color(0xFF059669),
    TransactionCategory.gift => const Color(0xFF65A30D),
    TransactionCategory.otherIncome => const Color(0xFF4D7C0F),
  };
}

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, required this.category, this.size = 44});

  final TransactionCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: category.color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(category.icon, color: category.color, size: size * 0.5),
    );
  }
}
