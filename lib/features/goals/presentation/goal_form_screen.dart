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
import '../domain/savings_goal.dart';
import 'goals_controller.dart';
import 'widgets/goal_card.dart';

class GoalFormScreen extends ConsumerStatefulWidget {
  const GoalFormScreen({super.key, this.initial});

  final SavingsGoal? initial;

  static Future<void> open(BuildContext context, {SavingsGoal? initial}) =>
      Navigator.of(context).push(
        MaterialPageRoute(fullscreenDialog: true, builder: (_) => GoalFormScreen(initial: initial)),
      );

  @override
  ConsumerState<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends ConsumerState<GoalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  // Errors stay hidden until the first submit, then update live as the user types.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  late final TextEditingController _name;
  late final TextEditingController _target;
  late final TextEditingController _saved;
  late GoalIcon _icon;
  DateTime? _deadline;
  bool _saving = false;

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final g = widget.initial;
    _name = TextEditingController(text: g?.name ?? '');
    _target = TextEditingController(text: g == null ? '' : Money.toInputText(g.targetMinor));
    _saved = TextEditingController(text: g == null ? '' : Money.toInputText(g.savedMinor));
    _icon = g?.icon ?? GoalIcon.savings;
    _deadline = g?.deadline;
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _saved.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? AppDates.addMonths(now, 6),
      firstDate: now,
      lastDate: DateTime(now.year + 50),
      helpText: 'Target date',
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }

    final target = Money.parseToMinor(_target.text)!;
    final saved = _saved.text.trim().isEmpty ? 0 : Money.parseToMinor(_saved.text)!;
    final controller = ref.read(goalsControllerProvider.notifier);
    setState(() => _saving = true);
    try {
      if (_isEditing) {
        await controller.edit(
          widget.initial!.copyWith(
            name: _name.text.trim(),
            targetMinor: target,
            savedMinor: saved,
            deadline: () => _deadline,
            icon: _icon,
          ),
        );
      } else {
        await controller.add(
          SavingsGoal(
            name: _name.text.trim(),
            targetMinor: target,
            savedMinor: saved,
            deadline: _deadline,
            icon: _icon,
            createdAt: ref.read(clockProvider)(),
          ),
        );
      }
      if (!mounted) return;
      context.showSnack(_isEditing ? 'Goal updated' : 'Goal created');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        context.showError(e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final symbol = ref.watch(currencyFormatterProvider).currency.symbol;
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit goal' : 'New savings goal')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidate,
          child: ResponsiveCenter(
            child: ListView(
              padding: const EdgeInsets.all(Gap.md),
              children: [
                TextFormField(
                  key: const Key('goalName'),
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Goal name',
                    hintText: 'e.g. New laptop',
                  ),
                  validator: (v) => Validators.name(v, field: 'Goal name'),
                ),
                const SizedBox(height: Gap.md),
                TextFormField(
                  key: const Key('goalTarget'),
                  controller: _target,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [DecimalInputFormatter()],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: 'Target amount', prefixText: '$symbol '),
                  validator: Validators.amount,
                ),
                const SizedBox(height: Gap.md),
                TextFormField(
                  controller: _saved,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [DecimalInputFormatter()],
                  decoration: InputDecoration(
                    labelText: _isEditing ? 'Saved so far' : 'Already saved (optional)',
                    prefixText: '$symbol ',
                  ),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? null : Validators.amount(v, allowZero: true),
                ),
                const SizedBox(height: Gap.md),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.event_rounded),
                    title: const Text('Target date'),
                    subtitle: Text(_deadline == null ? 'Optional' : AppDates.fullDate(_deadline!)),
                    trailing: _deadline == null
                        ? const Icon(Icons.chevron_right_rounded)
                        : IconButton(
                            tooltip: 'Clear date',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() => _deadline = null),
                          ),
                    onTap: _pickDeadline,
                  ),
                ),
                const SizedBox(height: Gap.lg),
                Text('Icon', style: context.textStyles.titleSmall),
                const SizedBox(height: Gap.sm),
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.sm,
                  children: [
                    for (final icon in GoalIcon.values)
                      ChoiceChip(
                        avatar: Icon(icon.icon, size: 18),
                        label: Text(icon.label),
                        selected: _icon == icon,
                        onSelected: (_) => setState(() => _icon = icon),
                      ),
                  ],
                ),
                const SizedBox(height: Gap.xl),
                FilledButton(
                  key: const Key('saveGoal'),
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(_isEditing ? 'Save changes' : 'Create goal'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
