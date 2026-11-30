import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/settings_repository.dart';
import '../domain/app_settings.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(sharedPreferencesProvider)),
);

/// The signed-in user's preferences. Rebuilds automatically when the user
/// changes, because it watches [currentUserIdProvider].
final settingsControllerProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

/// Derived formatter; widgets that only need formatting watch this.
final currencyFormatterProvider = Provider<CurrencyFormatter>((ref) {
  final currency = ref.watch(settingsControllerProvider.select((s) => s.currency));
  return CurrencyFormatter(currency);
});

class SettingsController extends Notifier<AppSettings> {
  SettingsRepository get _repository => ref.read(settingsRepositoryProvider);
  int? get _userId => ref.read(currentUserIdProvider);

  @override
  AppSettings build() {
    final userId = ref.watch(currentUserIdProvider);
    return ref.watch(settingsRepositoryProvider).load(userId);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _repository.saveThemeMode(mode);
  }

  Future<void> setCurrency(AppCurrency currency) async {
    final userId = _userId;
    if (userId == null) return;
    state = state.copyWith(currency: currency);
    await _repository.saveCurrency(userId, currency);
  }

  Future<void> setMonthlyBudget(int? budgetMinor) async {
    final userId = _userId;
    if (userId == null) return;
    state = state.copyWith(monthlyBudgetMinor: () => budgetMinor);
    await _repository.saveMonthlyBudget(userId, budgetMinor);
  }

  Future<void> completeOnboarding({
    required AppCurrency currency,
    required int? monthlyBudgetMinor,
  }) async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.saveCurrency(userId, currency);
    await _repository.saveMonthlyBudget(userId, monthlyBudgetMinor);
    await _repository.saveOnboardingComplete(userId);
    state = state.copyWith(
      currency: currency,
      monthlyBudgetMinor: () => monthlyBudgetMinor,
      onboardingComplete: true,
    );
  }
}
