import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Open storage before the first frame. Both run in parallel.
    final (prefs, database) = await (SharedPreferences.getInstance(), AppDatabase.open()).wait;

    runApp(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(database),
        ],
        child: const FinanceApp(),
      ),
    );
  } catch (error, stackTrace) {
    // Storage could not be opened (e.g. disk full). Show a clear message
    // instead of a blank screen or a crash.
    debugPrint('Startup failed: $error\n$stackTrace');
    runApp(const _StartupErrorApp());
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              "The app couldn't open its local storage. Please restart the app. "
              'If the problem continues, check that your device has free space.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
