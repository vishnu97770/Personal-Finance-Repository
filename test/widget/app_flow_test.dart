import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance/app.dart';
import 'package:personal_finance/core/database/app_database.dart';
import 'package:personal_finance/core/providers.dart';
import 'package:personal_finance/features/auth/presentation/auth_screen.dart';
import 'package:personal_finance/features/home/presentation/home_shell.dart';
import 'package:personal_finance/features/onboarding/presentation/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_database.dart';

/// Drives the real app (real repositories, real SQLite in memory) through
/// the main demo journey.
void main() {
  late AppDatabase database;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<void> launchApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        // A fresh scope each launch simulates restarting the app.
        key: UniqueKey(),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(database),
        ],
        child: const FinanceApp(),
      ),
    );
    await settle(tester);
  }

  Future<void> enter(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  testWidgets('sign up → onboarding → add expense → data survives restart', (tester) async {
    database = (await tester.runAsync(openTestDatabase))!;
    addTearDown(() => tester.runAsync(database.close));

    await launchApp(tester);
    expect(find.byType(AuthScreen), findsOneWidget);

    // Sign up.
    await tap(tester, find.byKey(const Key('authToggle')));
    await enter(tester, 'usernameField', 'Priya Sharma');
    await enter(tester, 'emailField', 'priya@example.com');
    await enter(tester, 'passwordField', 'secret123');
    await tap(tester, find.byKey(const Key('authSubmit')));

    // Onboarding: welcome → currency → budget.
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await tap(tester, find.byKey(const Key('onboardingNext')));
    await tap(tester, find.byKey(const Key('onboardingNext')));
    await enter(tester, 'onboardingBudget', '20000');
    await tap(tester, find.byKey(const Key('onboardingNext')));

    expect(find.byType(HomeShell), findsOneWidget);

    // Add an expense from the dashboard.
    await tap(tester, find.widgetWithText(FloatingActionButton, 'Add'));
    await enter(tester, 'amountField', '250');
    await tap(tester, find.widgetWithText(ChoiceChip, 'Food & Dining'));
    await enter(tester, 'noteField', 'Lunch');
    await tap(tester, find.byKey(const Key('saveTransaction')));

    // Back on the dashboard, which reflects the new expense.
    expect(find.byKey(const Key('saveTransaction')), findsNothing);
    expect(find.text('Lunch'), findsWidgets);
    final net = tester.widget<Text>(find.byKey(const Key('monthNet'))).data!;
    expect(net, '−₹250.00'); // typographic minus, default currency INR

    // "Restart" the app: the session and the data are restored from storage.
    await launchApp(tester);
    expect(find.byType(AuthScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.text('Lunch'), findsWidgets);
  });

  testWidgets('a wrong password shows an error and stays on sign-in', (tester) async {
    database = (await tester.runAsync(openTestDatabase))!;
    addTearDown(() => tester.runAsync(database.close));

    await launchApp(tester);
    await enter(tester, 'emailField', 'nobody@example.com');
    await enter(tester, 'passwordField', 'wrongpass1');
    await tap(tester, find.byKey(const Key('authSubmit')));

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('Invalid email or password.'), findsOneWidget);
  });

  testWidgets('field errors appear only after submit and clear as soon as fixed', (tester) async {
    database = (await tester.runAsync(openTestDatabase))!;
    addTearDown(() => tester.runAsync(database.close));

    await launchApp(tester);
    // Typing before the first submit shows no errors.
    await enter(tester, 'emailField', 'not-an-email');
    expect(find.text('Please enter a valid email address.'), findsNothing);

    await tap(tester, find.byKey(const Key('authSubmit')));
    expect(find.text('Please enter a valid email address.'), findsOneWidget);

    // Fixing the field clears its error without pressing submit again.
    await enter(tester, 'emailField', 'demo@example.com');
    expect(find.text('Please enter a valid email address.'), findsNothing);
  });
}

/// Lets real database I/O finish (it runs outside the test's fake clock)
/// and then renders the resulting frames. Avoids `pumpAndSettle`, which
/// never returns while a loading spinner is animating.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
