import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../domain/app_settings.dart';
import 'budget_dialog.dart';
import 'settings_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _pickCurrency(BuildContext context, WidgetRef ref, AppCurrency current) async {
    final picked = await showDialog<AppCurrency>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Currency'),
        children: [
          RadioGroup<AppCurrency>(
            groupValue: current,
            onChanged: (c) => Navigator.pop(dialogContext, c),
            child: Column(
              children: [
                for (final c in AppCurrency.values)
                  RadioListTile<AppCurrency>(
                    value: c,
                    title: Text('${c.displayName} (${c.symbol})'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (picked != null) {
      await ref.read(settingsControllerProvider.notifier).setCurrency(picked);
    }
  }

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete all transactions?',
      message:
          'Every income and expense you have recorded will be permanently '
          'deleted. This cannot be undone.',
      confirmLabel: 'Delete all',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(transactionsControllerProvider.notifier).removeAll();
      if (context.mounted) context.showSnack('All transactions deleted');
    } catch (e) {
      if (context.mounted) context.showError(e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final formatter = ref.watch(currencyFormatterProvider);
    final hasTransactions =
        (ref.watch(transactionsControllerProvider).valueOrNull ?? const []).isNotEmpty;

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(Gap.sm, Gap.lg, Gap.sm, Gap.sm),
      child: Text(
        text,
        style: context.textStyles.labelLarge?.copyWith(color: context.colors.primary),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ResponsiveCenter(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: Gap.md),
          children: [
            header('Money'),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.currency_exchange_rounded),
                    title: const Text('Currency'),
                    subtitle: Text(
                      '${settings.currency.displayName} (${settings.currency.symbol})',
                    ),
                    onTap: () => _pickCurrency(context, ref, settings.currency),
                  ),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.track_changes_rounded),
                    title: const Text('Monthly budget'),
                    subtitle: Text(
                      settings.monthlyBudgetMinor == null
                          ? 'Not set'
                          : formatter.format(settings.monthlyBudgetMinor!),
                    ),
                    onTap: () => showBudgetDialog(context),
                  ),
                ],
              ),
            ),
            header('Appearance'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Gap.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Theme'),
                    const SizedBox(height: Gap.sm),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('System'),
                            icon: Icon(Icons.brightness_auto_rounded),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Light'),
                            icon: Icon(Icons.light_mode_rounded),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                            icon: Icon(Icons.dark_mode_rounded),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (s) =>
                            ref.read(settingsControllerProvider.notifier).setThemeMode(s.first),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            header('Data'),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                enabled: hasTransactions,
                leading: Icon(Icons.delete_forever_rounded, color: context.colors.error),
                title: Text(
                  'Delete all transactions',
                  style: TextStyle(color: hasTransactions ? context.colors.error : null),
                ),
                subtitle: const Text('Goals and settings are kept'),
                onTap: () => _deleteAll(context, ref),
              ),
            ),
            const SizedBox(height: Gap.xl),
          ],
        ),
      ),
    );
  }
}
