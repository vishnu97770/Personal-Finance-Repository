import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'database/app_database.dart';

/// App-wide infrastructure providers.
///
/// These are created asynchronously in `main()` (opening a database takes
/// time) and injected with `ProviderScope(overrides: [...])`. Tests override
/// them with an in-memory database and mock preferences.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override sharedPreferencesProvider in main()'),
);

final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('Override appDatabaseProvider in main()'),
);

/// The current time. Injected so that "this month" logic is testable.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
