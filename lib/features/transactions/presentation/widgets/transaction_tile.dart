import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../settings/presentation/settings_controller.dart';
import '../../domain/finance_transaction.dart';
import 'category_style.dart';

class TransactionTile extends ConsumerWidget {
  const TransactionTile({super.key, required this.transaction, this.onTap, this.showDate = false});

  final FinanceTransaction transaction;
  final VoidCallback? onTap;

  /// Dates are hidden inside day-grouped lists, shown elsewhere.
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formatter = ref.watch(currencyFormatterProvider);
    final t = transaction;
    final amountColor = t.isIncome ? context.financeColors.income : context.colors.onSurface;
    final subtitle = [
      if (t.note.trim().isNotEmpty) t.category.label,
      if (showDate) DateFormat('d MMM').format(t.date),
    ].join(' · ');

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 2),
      leading: CategoryAvatar(category: t.category),
      title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle.isEmpty ? null : Text(subtitle, maxLines: 1),
      trailing: Text(
        formatter.signed(t.signedAmountMinor),
        style: context.textStyles.titleSmall?.copyWith(
          color: amountColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
