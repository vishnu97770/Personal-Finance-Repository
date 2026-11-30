import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const appVersion = '1.0.0';

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String title, String body) => ListTile(
      leading: Icon(icon, color: context.colors.primary),
      title: Text(title),
      subtitle: Text(body),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ResponsiveCenter(
        child: ListView(
          padding: const EdgeInsets.all(Gap.md),
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.colors.primaryContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 40,
                  color: context.colors.primary,
                ),
              ),
            ),
            const SizedBox(height: Gap.md),
            Text(
              'Personal Finance',
              textAlign: TextAlign.center,
              style: context.textStyles.headlineSmall,
            ),
            Text(
              'Version $appVersion',
              textAlign: TextAlign.center,
              style: context.textStyles.bodyMedium,
            ),
            const SizedBox(height: Gap.lg),
            Card(
              child: Column(
                children: [
                  item(
                    Icons.offline_bolt_rounded,
                    'Offline first',
                    'Works without an internet connection. Nothing is sent to a server.',
                  ),
                  item(
                    Icons.storage_rounded,
                    'Stored on your device',
                    'Transactions and goals are saved in a local SQLite database; '
                        'preferences in SharedPreferences.',
                  ),
                  item(
                    Icons.lock_rounded,
                    'Private by design',
                    'Each account only sees its own data, and passwords are stored '
                        'as salted hashes.',
                  ),
                  item(
                    Icons.code_rounded,
                    'Built with Flutter',
                    'Flutter, Dart, Riverpod and SQLite, following a layered '
                        '(presentation / domain / data) architecture.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: Gap.md),
            Center(
              child: TextButton(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: 'Personal Finance',
                  applicationVersion: appVersion,
                ),
                child: const Text('Open-source licences'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
