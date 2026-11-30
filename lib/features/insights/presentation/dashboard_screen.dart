import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../goals/presentation/goals_controller.dart';
import '../../goals/presentation/widgets/goal_card.dart';
import '../../home/presentation/home_shell.dart';
import '../../settings/presentation/budget_dialog.dart';
import '../../settings/presentation/settings_controller.dart';
import '../../transactions/domain/finance_transaction.dart';
import '../../transactions/presentation/transaction_form_screen.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../../transactions/presentation/widgets/transaction_tile.dart';
import '../domain/finance_calculator.dart';
import 'insights_providers.dart';
import 'widgets/category_breakdown.dart';

/// Home screen: insights at the top, recent activity below (design doc §UI).
///
/// Each section is its own widget that watches only the provider it needs,
/// so e.g. editing a goal rebuilds the goals card, not the whole dashboard.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(transactionsControllerProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'dashboard-add',
        onPressed: () => TransactionFormScreen.open(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
      body: SafeArea(
        child: async.when(
          loading: () => const SkeletonList(),
          error: (e, _) => ErrorView(
            message: userFriendlyMessage(e),
            onRetry: () => ref.invalidate(transactionsControllerProvider),
          ),
          data: (transactions) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(transactionsControllerProvider);
              ref.invalidate(goalsControllerProvider);
              await ref.read(transactionsControllerProvider.future);
            },
            child: ResponsiveCenter(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 96),
                children: [
                  const _Greeting(),
                  const SizedBox(height: Gap.lg),
                  const _BalanceCard(),
                  const SizedBox(height: Gap.md),
                  const _BudgetCard(),
                  const SizedBox(height: Gap.lg),
                  if (transactions.isEmpty)
                    SurfaceCard(
                      child: EmptyState(
                        compact: true,
                        icon: Icons.account_balance_wallet_rounded,
                        title: 'Start tracking',
                        message:
                            'Add your first expense or income and your insights will appear here.',
                        actionLabel: 'Add transaction',
                        onAction: () => TransactionFormScreen.open(context),
                      ),
                    )
                  else ...[
                    const _SpendingCard(),
                    const SizedBox(height: Gap.lg),
                    const _GoalsPreview(),
                    const _RecentTransactions(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final hour = ref.watch(clockProvider)().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: context.textStyles.bodyLarge?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              Text(
                user?.displayName ?? '',
                style: context.textStyles.headlineSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => ref.read(homeTabProvider.notifier).select(HomeTab.profile),
          child: CircleAvatar(
            radius: 24,
            backgroundColor: context.colors.primaryContainer,
            child: Text(
              user?.initials ?? '',
              style: TextStyle(
                color: context.colors.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BalanceCard extends ConsumerWidget {
  const _BalanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(currentMonthSummaryProvider);
    final balance = ref.watch(balanceProvider);
    final formatter = ref.watch(currencyFormatterProvider);
    final scheme = context.colors;
    final onCard = scheme.onPrimary;

    return Container(
      padding: const EdgeInsets.all(Gap.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, Color.lerp(scheme.primary, scheme.tertiary, 0.6)!],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Net this month · ${AppDates.monthLabel(summary.month)}',
            style: context.textStyles.bodyMedium?.copyWith(color: onCard.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: Gap.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatter.signed(summary.netMinor),
              key: const Key('monthNet'),
              style: context.textStyles.headlineMedium?.copyWith(color: onCard, fontSize: 32),
            ),
          ),
          const SizedBox(height: Gap.xs),
          Text(
            'Overall balance ${formatter.signed(balance)}',
            style: context.textStyles.bodySmall?.copyWith(color: onCard.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: Gap.lg),
          Row(
            children: [
              Expanded(
                child: _FlowStat(
                  icon: Icons.south_west_rounded,
                  label: 'Income',
                  value: formatter.format(summary.incomeMinor),
                  color: onCard,
                ),
              ),
              Expanded(
                child: _FlowStat(
                  icon: Icons.north_east_rounded,
                  label: 'Expenses',
                  value: formatter.format(summary.expenseMinor),
                  valueKey: const Key('monthExpenses'),
                  color: onCard,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FlowStat extends StatelessWidget {
  const _FlowStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.valueKey,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.18), shape: BoxShape.circle),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: Gap.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: context.textStyles.labelSmall?.copyWith(
                  color: color.withValues(alpha: 0.85),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  key: valueKey,
                  style: context.textStyles.titleSmall?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BudgetCard extends ConsumerWidget {
  const _BudgetCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(currentBudgetStatusProvider);
    final formatter = ref.watch(currencyFormatterProvider);

    if (status == null) {
      return SurfaceCard(
        onTap: () => showBudgetDialog(context),
        child: Row(
          children: [
            Icon(Icons.track_changes_rounded, color: context.colors.primary),
            const SizedBox(width: Gap.md),
            const Expanded(
              child: Text('Set a monthly budget to see how much you can still spend.'),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      );
    }

    final fc = context.financeColors;
    final (color, headline) = switch (status.level) {
      BudgetLevel.onTrack => (
        context.colors.primary,
        '${formatter.format(status.remainingMinor)} left',
      ),
      BudgetLevel.warning => (fc.warning, 'Only ${formatter.format(status.remainingMinor)} left'),
      BudgetLevel.exceeded => (
        fc.expense,
        '${formatter.format(-status.remainingMinor)} over budget',
      ),
    };

    return SurfaceCard(
      onTap: () => showBudgetDialog(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Monthly budget', style: context.textStyles.titleSmall)),
              Text(
                '${formatter.format(status.spentMinor)} / ${formatter.format(status.budgetMinor)}',
                style: context.textStyles.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: Gap.sm + 4),
          AnimatedProgressBar(value: status.usedFraction, color: color),
          const SizedBox(height: Gap.sm + 4),
          Row(
            children: [
              Expanded(
                child: Text(headline, style: context.textStyles.titleSmall?.copyWith(color: color)),
              ),
              if (status.level != BudgetLevel.exceeded && status.daysLeft > 0)
                Text(
                  '≈ ${formatter.format(status.dailyAllowanceMinor)}/day',
                  style: context.textStyles.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpendingCard extends ConsumerWidget {
  const _SpendingCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(currentMonthSummaryProvider);
    void openAnalytics() => ref.read(homeTabProvider.notifier).select(HomeTab.analytics);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Spending by category',
          actionLabel: 'Details',
          onAction: openAnalytics,
        ),
        SurfaceCard(
          onTap: openAnalytics,
          child: summary.expenseMinor == 0
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: Gap.md),
                  child: Text('No expenses recorded this month yet.'),
                )
              : SpendingDonut(summary: summary),
        ),
      ],
    );
  }
}

class _GoalsPreview extends ConsumerWidget {
  const _GoalsPreview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalsControllerProvider).valueOrNull ?? const [];
    final active = goals.where((g) => !g.isCompleted).take(2).toList();
    if (active.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Savings goals',
            actionLabel: 'See all',
            onAction: () => ref.read(homeTabProvider.notifier).select(HomeTab.goals),
          ),
          for (final g in active)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.sm),
              child: GoalCard(
                goal: g,
                compact: true,
                onTap: () => ref.read(homeTabProvider.notifier).select(HomeTab.goals),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecentTransactions extends ConsumerWidget {
  const _RecentTransactions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentTransactionsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Recent activity',
          actionLabel: 'See all',
          onAction: () => ref.read(homeTabProvider.notifier).select(HomeTab.transactions),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final FinanceTransaction t in recent)
                TransactionTile(
                  transaction: t,
                  showDate: true,
                  onTap: () => TransactionFormScreen.open(context, initial: t),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
