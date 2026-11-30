import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';

typedef _Faq = ({String question, String answer});

const List<_Faq> _faqs = [
  (
    question: 'How do I add a transaction?',
    answer:
        'Tap the "Add" button on the Home or Activity tab. Choose Expense or Income, '
        'enter the amount, pick a category, and optionally change the date or add a note.',
  ),
  (
    question: 'How do I edit or delete a transaction?',
    answer:
        'Tap any transaction to edit it; the trash icon in the top bar deletes it. '
        'On the Activity tab you can also swipe a transaction left to delete it, '
        'and tap "Undo" if you change your mind.',
  ),
  (
    question: 'How does the monthly budget work?',
    answer:
        'Set a budget during setup or in Profile → Settings. The Home tab then shows how much '
        'you have left and a suggested daily limit. The bar turns amber at 80% and red '
        'when you go over.',
  ),
  (
    question: 'How do savings goals work?',
    answer:
        'Create a goal with a target amount and an optional date. Tap a goal to add or '
        'withdraw money. If you set a date, the app calculates how much to save each month.',
  ),
  (
    question: 'Where can I see my spending patterns?',
    answer:
        'The Insights tab shows a category breakdown for any month, your savings rate, '
        'average daily spend and a six-month income vs expense chart.',
  ),
  (
    question: 'Can I change the currency?',
    answer:
        'Yes, in Profile → Settings → Currency. Amounts are only re-labelled, not '
        'converted between currencies.',
  ),
  (
    question: 'Is my data private?',
    answer:
        'Everything is stored only on this device. Each account sees only its own data, '
        'and passwords are stored as salted hashes, never in plain text.',
  ),
  (question: 'Does the app need internet?', answer: 'No. The app works fully offline.'),
];

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & FAQ')),
      body: ResponsiveCenter(
        child: ListView.separated(
          padding: const EdgeInsets.all(Gap.md),
          itemCount: _faqs.length,
          separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
          itemBuilder: (context, i) => Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(_faqs[i].question, style: context.textStyles.titleSmall),
              childrenPadding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.md),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(_faqs[i].answer)],
            ),
          ),
        ),
      ),
    );
  }
}
