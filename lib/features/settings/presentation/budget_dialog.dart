import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import 'settings_controller.dart';

/// Edits the monthly budget. Used from the dashboard and the settings screen.
Future<void> showBudgetDialog(BuildContext context) {
  return showDialog<void>(context: context, builder: (_) => const _BudgetDialog());
}

class _BudgetDialog extends ConsumerStatefulWidget {
  const _BudgetDialog();

  @override
  ConsumerState<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends ConsumerState<_BudgetDialog> {
  final _formKey = GlobalKey<FormState>();

  // Errors stay hidden until the first submit, then update live as the user types.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final current = ref.read(settingsControllerProvider).monthlyBudgetMinor;
    _controller = TextEditingController(text: current == null ? '' : Money.toInputText(current));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save(int? budgetMinor) async {
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(settingsControllerProvider.notifier).setMonthlyBudget(budgetMinor);
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(budgetMinor == null ? 'Budget removed' : 'Monthly budget saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    return AlertDialog(
      title: const Text('Monthly budget'),
      content: Form(
        key: _formKey,
        autovalidateMode: _autovalidate,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('How much do you want to spend at most each month?'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [DecimalInputFormatter()],
              decoration: InputDecoration(
                labelText: 'Budget',
                prefixText: '${settings.currency.symbol} ',
              ),
              validator: Validators.amount,
            ),
          ],
        ),
      ),
      actions: [
        if (settings.monthlyBudgetMinor != null)
          TextButton(onPressed: () => _save(null), child: const Text('Remove')),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              _save(Money.parseToMinor(_controller.text));
            } else {
              setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
