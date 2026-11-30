import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/errors/app_exception.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/common_widgets.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/auth/presentation/auth_screen.dart';
import 'features/home/presentation/home_shell.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/settings/presentation/settings_controller.dart';

class FinanceApp extends ConsumerWidget {
  const FinanceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(settingsControllerProvider.select((s) => s.themeMode));
    return MaterialApp(
      title: 'Personal Finance',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const AuthGate(),
    );
  }
}

/// Chooses the root screen from app state instead of imperative navigation:
///
///   restoring session → splash
///   signed out        → AuthScreen
///   not onboarded     → OnboardingScreen
///   otherwise         → HomeShell
///
/// Signing in or out only changes state; this widget reacts to it, so there
/// is no way to end up on the wrong screen with a stale back stack.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final onboarded = ref.watch(settingsControllerProvider.select((s) => s.onboardingComplete));

    final Widget child = auth.when(
      loading: () => const _Splash(),
      error: (e, _) => Scaffold(
        body: ErrorView(
          message: userFriendlyMessage(e),
          onRetry: () => ref.invalidate(authControllerProvider),
        ),
      ),
      data: (user) {
        if (user == null) return const AuthScreen();
        if (!onboarded) return const OnboardingScreen();
        return const HomeShell();
      },
    );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: KeyedSubtree(key: ValueKey(child.runtimeType), child: child),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Icon(Icons.account_balance_wallet_rounded, size: 56, color: context.colors.primary),
      ),
    );
  }
}
