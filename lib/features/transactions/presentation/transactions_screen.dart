import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';
import '../../settings/presentation/settings_controller.dart';
import '../domain/finance_transaction.dart';
import '../domain/transaction_filter.dart';
import 'transaction_form_screen.dart';
import 'transactions_controller.dart';
import 'widgets/transaction_tile.dart';

/// Full transaction history: search, filter by type, grouped by day,
/// swipe to delete (with undo), tap to edit.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();
  TransactionType? _typeFilter;
  String _query = '';
  bool _searching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) {
        _searchController.clear();
        _query = '';
      }
    });
  }

  Future<void> _delete(FinanceTransaction t) async {
    final controller = ref.read(transactionsControllerProvider.notifier);
    try {
      final removed = await controller.remove(t.id!);
      if (!mounted || removed == null) return;
      context.showSnack(
        'Transaction deleted',
        action: SnackBarAction(label: 'Undo', onPressed: () => controller.restore(removed)),
      );
    } catch (e) {
      if (mounted) context.showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(transactionsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search notes or categories',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
                onChanged: (v) => setState(() => _query = v),
              )
            : const Text('Transactions'),
        actions: [
          IconButton(
            tooltip: _searching ? 'Close search' : 'Search',
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
            onPressed: _toggleSearch,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-transaction',
        onPressed: () => TransactionFormScreen.open(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
      body: async.when(
        loading: () => const SkeletonList(header: false),
        error: (e, _) => ErrorView(
          message: userFriendlyMessage(e),
          onRetry: () => ref.invalidate(transactionsControllerProvider),
        ),
        data: (all) {
          if (all.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_rounded,
              title: 'No transactions yet',
              message: 'Track where your money goes by adding your first income or expense.',
              actionLabel: 'Add transaction',
              onAction: () => TransactionFormScreen.open(context),
            );
          }
          final filtered = filterTransactions(all, type: _typeFilter, query: _query);
          return ResponsiveCenter(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.sm),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<TransactionType?>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: null, label: Text('All')),
                        ButtonSegment(value: TransactionType.expense, label: Text('Expenses')),
                        ButtonSegment(value: TransactionType.income, label: Text('Income')),
                      ],
                      selected: {_typeFilter},
                      onSelectionChanged: (s) => setState(() => _typeFilter = s.first),
                    ),
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? const EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'No matches',
                          message: 'Try a different search or filter.',
                        )
                      : _GroupedList(groups: groupByDay(filtered), onDelete: _delete),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _GroupedList extends ConsumerWidget {
  const _GroupedList({required this.groups, required this.onDelete});

  final List<DayGroup> groups;
  final ValueChanged<FinanceTransaction> onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formatter = ref.watch(currencyFormatterProvider);
    final now = ref.watch(clockProvider)();

    // Flatten into headers + rows so ListView.builder only builds what is
    // visible, which keeps long histories smooth.
    final rows = <Object>[];
    for (final g in groups) {
      rows
        ..add(g)
        ..addAll(g.transactions);
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        if (row is DayGroup) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, Gap.xs),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppDates.relativeDay(row.day, now),
                    style: context.textStyles.labelLarge?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(
                  formatter.signed(row.netMinor),
                  style: context.textStyles.labelLarge?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        }
        final t = row as FinanceTransaction;
        return Dismissible(
          key: ValueKey('tx-${t.id}'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: Gap.lg),
            color: context.colors.errorContainer,
            child: Icon(Icons.delete_outline_rounded, color: context.colors.onErrorContainer),
          ),
          onDismissed: (_) => onDelete(t),
          child: TransactionTile(
            transaction: t,
            onTap: () => TransactionFormScreen.open(context, initial: t),
          ),
        );
      },
    );
  }
}
