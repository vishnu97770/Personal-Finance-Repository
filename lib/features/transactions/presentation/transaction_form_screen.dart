import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';
import '../../settings/presentation/settings_controller.dart';
import '../domain/finance_transaction.dart';
import 'transactions_controller.dart';
import 'widgets/category_style.dart';

/// Add or edit a transaction in a single form, with sensible defaults
/// (expense, today), as the design doc describes.
class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.initial,
    this.initialType = TransactionType.expense,
  });

  /// The transaction being edited, or `null` to add a new one.
  final FinanceTransaction? initial;
  final TransactionType initialType;

  static Future<void> open(
    BuildContext context, {
    FinanceTransaction? initial,
    TransactionType type = TransactionType.expense,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => TransactionFormScreen(initial: initial, initialType: type),
      ),
    );
  }

  @override
  ConsumerState<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  // Errors stay hidden until the first submit, then update live as the user types.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late TransactionType _type;
  TransactionCategory? _category;
  late DateTime _date;
  bool _saving = false;

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _type = initial?.type ?? widget.initialType;
    _category = initial?.category;
    _date = initial?.date ?? ref.read(clockProvider)();
    _amountController = TextEditingController(
      text: initial == null ? '' : Money.toInputText(initial.amountMinor),
    );
    _noteController = TextEditingController(text: initial?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _changeType(TransactionType type) {
    setState(() {
      _type = type;
      if (_category?.type != type) _category = null;
    });
  }

  Future<void> _pickDate() async {
    final now = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) {
      // Keep the original time of day so ordering within a day is stable.
      setState(
        () => _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
          _date.second,
        ),
      );
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }

    final transaction = FinanceTransaction(
      id: widget.initial?.id,
      type: _type,
      amountMinor: Money.parseToMinor(_amountController.text)!,
      category: _category!,
      date: _date,
      note: _noteController.text.trim(),
    );

    setState(() => _saving = true);
    final controller = ref.read(transactionsControllerProvider.notifier);
    try {
      if (_isEditing) {
        await controller.edit(transaction);
      } else {
        await controller.add(transaction);
      }
      if (!mounted) return;
      final label = transaction.isIncome ? 'Income' : 'Expense';
      context.showSnack(_isEditing ? '$label updated' : '$label added');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        context.showError(e);
      }
    }
  }

  Future<void> _delete() async {
    final initial = widget.initial!;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete transaction?',
      message: 'This will permanently remove "${initial.title}".',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final controller = ref.read(transactionsControllerProvider.notifier);
    try {
      final removed = await controller.remove(initial.id!);
      if (!mounted) return;
      context.showSnack(
        'Transaction deleted',
        action: removed == null
            ? null
            : SnackBarAction(label: 'Undo', onPressed: () => controller.restore(removed)),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) context.showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = ref.watch(currencyFormatterProvider).currency;
    final accent = _type == TransactionType.income
        ? context.financeColors.income
        : context.financeColors.expense;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit transaction' : 'New transaction'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidate,
          child: ResponsiveCenter(
            child: ListView(
              padding: const EdgeInsets.all(Gap.md),
              children: [
                SegmentedButton<TransactionType>(
                  segments: const [
                    ButtonSegment(
                      value: TransactionType.expense,
                      label: Text('Expense'),
                      icon: Icon(Icons.arrow_upward_rounded),
                    ),
                    ButtonSegment(
                      value: TransactionType.income,
                      label: Text('Income'),
                      icon: Icon(Icons.arrow_downward_rounded),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (s) => _changeType(s.first),
                ),
                const SizedBox(height: Gap.lg),
                TextFormField(
                  key: const Key('amountField'),
                  controller: _amountController,
                  autofocus: !_isEditing,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [DecimalInputFormatter()],
                  textInputAction: TextInputAction.next,
                  style: context.textStyles.headlineMedium?.copyWith(color: accent),
                  decoration: InputDecoration(
                    labelText: 'Amount',
                    prefixText: '${currency.symbol} ',
                    prefixStyle: context.textStyles.headlineMedium?.copyWith(color: accent),
                  ),
                  validator: Validators.amount,
                ),
                const SizedBox(height: Gap.lg),
                Text('Category', style: context.textStyles.titleSmall),
                const SizedBox(height: Gap.sm),
                FormField<TransactionCategory>(
                  // Re-create when the type changes so the selection resets.
                  key: ValueKey(_type),
                  initialValue: _category,
                  validator: (_) => _category == null ? 'Please choose a category.' : null,
                  builder: (field) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: Gap.sm,
                        runSpacing: Gap.sm,
                        children: [
                          for (final c in TransactionCategory.forType(_type))
                            ChoiceChip(
                              avatar: Icon(c.icon, size: 18, color: c.color),
                              label: Text(c.label),
                              selected: _category == c,
                              onSelected: (_) {
                                setState(() => _category = c);
                                field.didChange(c);
                              },
                            ),
                        ],
                      ),
                      if (field.hasError)
                        Padding(
                          padding: const EdgeInsets.only(top: Gap.sm, left: 12),
                          child: Text(
                            field.errorText!,
                            style: context.textStyles.bodySmall?.copyWith(
                              color: context.colors.error,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Gap.lg),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.calendar_today_rounded),
                    title: const Text('Date'),
                    trailing: Text(
                      AppDates.relativeDay(_date, ref.read(clockProvider)()),
                      style: context.textStyles.titleSmall,
                    ),
                    onTap: _pickDate,
                  ),
                ),
                const SizedBox(height: Gap.md),
                TextFormField(
                  key: const Key('noteField'),
                  controller: _noteController,
                  maxLength: Validators.maxNoteLength,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    hintText: 'e.g. Lunch with team',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                  validator: Validators.note,
                  onFieldSubmitted: (_) => _save(),
                ),
                const SizedBox(height: Gap.lg),
                FilledButton(
                  key: const Key('saveTransaction'),
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(_isEditing ? 'Save changes' : 'Add transaction'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
