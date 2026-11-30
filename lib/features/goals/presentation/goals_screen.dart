import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';
import '../../settings/presentation/settings_controller.dart';
import '../domain/savings_goal.dart';
import 'goal_form_screen.dart';
import 'goals_controller.dart';
import 'widgets/goal_card.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(goalsControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Savings goals')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-goal',
        onPressed: () => GoalFormScreen.open(context),
        icon: const Icon(Icons.flag_rounded),
        label: const Text('New goal'),
      ),
      body: async.when(
        loading: () => const SkeletonList(header: false),
        error: (e, _) => ErrorView(
          message: userFriendlyMessage(e),
          onRetry: () => ref.invalidate(goalsControllerProvider),
        ),
        data: (goals) {
          if (goals.isEmpty) {
            return EmptyState(
              icon: Icons.savings_rounded,
              title: 'No goals yet',
              message:
                  'Saving for a trip, a laptop or an emergency fund? Create a goal and track your progress.',
              actionLabel: 'Create a goal',
              onAction: () => GoalFormScreen.open(context),
            );
          }
          return ResponsiveCenter(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, 96),
              children: [
                _GoalsOverview(goals: goals),
                const SizedBox(height: Gap.lg),
                for (final g in goals)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Gap.sm + 4),
                    child: GoalCard(goal: g, onTap: () => _showActions(context, ref, g)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showActions(BuildContext context, WidgetRef ref, SavingsGoal goal) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.sm),
              child: Text(goal.name, style: sheetContext.textStyles.titleLarge),
            ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline_rounded),
              title: const Text('Add money'),
              onTap: () {
                Navigator.pop(sheetContext);
                _showContribution(context, ref, goal, withdraw: false);
              },
            ),
            if (goal.savedMinor > 0)
              ListTile(
                leading: const Icon(Icons.remove_circle_outline_rounded),
                title: const Text('Withdraw money'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showContribution(context, ref, goal, withdraw: true);
                },
              ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit goal'),
              onTap: () {
                Navigator.pop(sheetContext);
                GoalFormScreen.open(context, initial: goal);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: sheetContext.colors.error),
              title: Text('Delete goal', style: TextStyle(color: sheetContext.colors.error)),
              onTap: () async {
                Navigator.pop(sheetContext);
                final ok = await showConfirmDialog(
                  context,
                  title: 'Delete goal?',
                  message: '"${goal.name}" and its progress will be removed.',
                  confirmLabel: 'Delete',
                  destructive: true,
                );
                if (!ok) return;
                try {
                  await ref.read(goalsControllerProvider.notifier).remove(goal.id!);
                  if (context.mounted) context.showSnack('Goal deleted');
                } catch (e) {
                  if (context.mounted) context.showError(e);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showContribution(
    BuildContext context,
    WidgetRef ref,
    SavingsGoal goal, {
    required bool withdraw,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => _ContributionDialog(goal: goal, withdraw: withdraw),
    );
  }
}

class _GoalsOverview extends ConsumerWidget {
  const _GoalsOverview({required this.goals});

  final List<SavingsGoal> goals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(currencyFormatterProvider);
    final saved = goals.fold<int>(0, (s, g) => s + g.savedMinor);
    final target = goals.fold<int>(0, (s, g) => s + g.targetMinor);
    final completed = goals.where((g) => g.isCompleted).length;

    return SurfaceCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total saved',
                  style: context.textStyles.labelMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(f.format(saved), style: context.textStyles.headlineSmall),
                ),
                Text('of ${f.format(target)}', style: context.textStyles.bodySmall),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$completed / ${goals.length}', style: context.textStyles.headlineSmall),
              Text('goals reached', style: context.textStyles.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContributionDialog extends ConsumerStatefulWidget {
  const _ContributionDialog({required this.goal, required this.withdraw});

  final SavingsGoal goal;
  final bool withdraw;

  @override
  ConsumerState<_ContributionDialog> createState() => _ContributionDialogState();
}

class _ContributionDialogState extends ConsumerState<_ContributionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final base = Validators.amount(value);
    if (base != null) return base;
    if (widget.withdraw && Money.parseToMinor(value!)! > widget.goal.savedMinor) {
      return "You can't withdraw more than you've saved.";
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = Money.parseToMinor(_controller.text)!;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final updated = await ref
          .read(goalsControllerProvider.notifier)
          .contribute(widget.goal, widget.withdraw ? -amount : amount);
      if (!mounted) return;
      Navigator.of(context).pop();
      final justCompleted = updated.isCompleted && !widget.goal.isCompleted;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            justCompleted
                ? 'Congratulations, you reached "${updated.name}"!'
                : widget.withdraw
                ? 'Withdrawal recorded'
                : 'Contribution added',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        context.showError(e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = ref.watch(currencyFormatterProvider);
    return AlertDialog(
      title: Text(widget.withdraw ? 'Withdraw money' : 'Add money'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.withdraw
                  ? 'Available: ${f.format(widget.goal.savedMinor)}'
                  : 'Remaining: ${f.format(widget.goal.remainingMinor)}',
            ),
            const SizedBox(height: Gap.md),
            TextFormField(
              controller: _controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [DecimalInputFormatter()],
              decoration: InputDecoration(labelText: 'Amount', prefixText: '${f.currency.symbol} '),
              validator: _validate,
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: _saving ? null : _submit,
          child: Text(widget.withdraw ? 'Withdraw' : 'Add'),
        ),
      ],
    );
  }
}
