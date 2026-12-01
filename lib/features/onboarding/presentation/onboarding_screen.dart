import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/presentation/settings_controller.dart';

/// Three-step first-run setup that captures the user's financial baseline:
/// welcome → currency → monthly budget. Shown once per account.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _pageCount = 3;

  final _pageController = PageController();
  final _budgetFormKey = GlobalKey<FormState>();
  // Errors stay hidden until the first submit, then update live as the user types.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  final _budgetController = TextEditingController();
  int _page = 0;
  late AppCurrency _currency = ref.read(settingsControllerProvider).currency;
  bool _saving = false;

  @override
  void dispose() {
    _pageController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    FocusScope.of(context).unfocus();
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finish({required bool skipBudget}) async {
    int? budget;
    if (!skipBudget && _budgetController.text.trim().isNotEmpty) {
      if (!_budgetFormKey.currentState!.validate()) {
        setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
        return;
      }
      budget = Money.parseToMinor(_budgetController.text);
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(settingsControllerProvider.notifier)
          .completeOnboarding(currency: _currency, monthlyBudgetMinor: budget);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        context.showError(e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(authControllerProvider).valueOrNull?.displayName ?? '';
    final isLast = _page == _pageCount - 1;

    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 520,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(Gap.md),
                child: Row(
                  children: [
                    for (var i = 0; i < _pageCount; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i <= _page
                                ? context.colors.primary
                                : context.colors.outlineVariant,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (p) => setState(() => _page = p),
                  children: [
                    _WelcomePage(name: name),
                    _CurrencyPage(
                      selected: _currency,
                      onChanged: (c) => setState(() => _currency = c),
                    ),
                    _BudgetPage(
                      formKey: _budgetFormKey,
                      autovalidateMode: _autovalidate,
                      controller: _budgetController,
                      currency: _currency,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Gap.md),
                child: Column(
                  children: [
                    FilledButton(
                      key: const Key('onboardingNext'),
                      onPressed: _saving
                          ? null
                          : () => isLast ? _finish(skipBudget: false) : _goTo(_page + 1),
                      child: Text(isLast ? 'Finish setup' : 'Continue'),
                    ),
                    const SizedBox(height: Gap.sm),
                    SizedBox(
                      height: 44,
                      child: _page == 0
                          ? null
                          : TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => isLast ? _finish(skipBudget: true) : _goTo(_page - 1),
                              child: Text(isLast ? 'Skip for now' : 'Back'),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepLayout extends StatelessWidget {
  const _StepLayout({required this.icon, required this.title, required this.subtitle, this.child});

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Gap.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.colors.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, size: 36, color: context.colors.primary),
          ),
          const SizedBox(height: Gap.lg),
          Text(title, style: context.textStyles.headlineSmall),
          const SizedBox(height: Gap.sm),
          Text(
            subtitle,
            style: context.textStyles.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          if (child != null) ...[const SizedBox(height: Gap.lg), child!],
        ],
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    Widget point(IconData icon, String title, String text) => Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: context.colors.primary),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.textStyles.titleSmall),
                Text(text, style: context.textStyles.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );

    return _StepLayout(
      icon: Icons.waving_hand_rounded,
      title: 'Hi $name, welcome!',
      subtitle: "Let's set up your account. It takes less than a minute.",
      child: Column(
        children: [
          point(
            Icons.edit_note_rounded,
            'Log in seconds',
            'Record income and expenses with smart categories.',
          ),
          point(
            Icons.insights_rounded,
            'Understand your spending',
            'See where your money goes, month by month.',
          ),
          point(
            Icons.savings_rounded,
            'Reach your goals',
            'Set savings goals and track your progress.',
          ),
        ],
      ),
    );
  }
}

class _CurrencyPage extends StatelessWidget {
  const _CurrencyPage({required this.selected, required this.onChanged});

  final AppCurrency selected;
  final ValueChanged<AppCurrency> onChanged;

  @override
  Widget build(BuildContext context) {
    return _StepLayout(
      icon: Icons.currency_exchange_rounded,
      title: 'Choose your currency',
      subtitle: 'All amounts will be shown in this currency. You can change it later.',
      child: RadioGroup<AppCurrency>(
        groupValue: selected,
        onChanged: (c) => onChanged(c!),
        child: Column(
          children: [
            for (final c in AppCurrency.values)
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.sm),
                child: Card(
                  child: RadioListTile<AppCurrency>(
                    value: c,
                    title: Text(c.displayName),
                    secondary: Text(c.symbol, style: context.textStyles.titleLarge),
                    subtitle: Text(c.code),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BudgetPage extends StatelessWidget {
  const _BudgetPage({
    required this.formKey,
    required this.autovalidateMode,
    required this.controller,
    required this.currency,
  });

  final GlobalKey<FormState> formKey;
  final AutovalidateMode autovalidateMode;
  final TextEditingController controller;
  final AppCurrency currency;

  @override
  Widget build(BuildContext context) {
    return _StepLayout(
      icon: Icons.track_changes_rounded,
      title: 'Set a monthly budget',
      subtitle:
          "We'll show how much you can still spend each month and warn you "
          'when you get close to the limit.',
      child: Form(
        key: formKey,
        autovalidateMode: autovalidateMode,
        child: TextFormField(
          key: const Key('onboardingBudget'),
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [DecimalInputFormatter()],
          decoration: InputDecoration(
            labelText: 'Monthly budget (optional)',
            prefixText: '${currency.symbol} ',
          ),
          validator: Validators.amount,
        ),
      ),
    );
  }
}
