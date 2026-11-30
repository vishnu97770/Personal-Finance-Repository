import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_settings.dart';

/// Reads and writes [AppSettings] in SharedPreferences.
///
/// Currency, budget and onboarding state are stored per user (keys are
/// prefixed with the user id) so two accounts on one device don't share
/// them. The theme is a device-wide preference.
class SettingsRepository {
  const SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'theme_mode';
  static String _currencyKey(int userId) => 'user_${userId}_currency';
  static String _budgetKey(int userId) => 'user_${userId}_monthly_budget_minor';
  static String _onboardedKey(int userId) => 'user_${userId}_onboarded';

  AppSettings load(int? userId) {
    final theme = ThemeMode.values.firstWhere(
      (m) => m.name == _prefs.getString(_themeKey),
      orElse: () => ThemeMode.system,
    );
    if (userId == null) return AppSettings(themeMode: theme);
    return AppSettings(
      currency: AppCurrency.fromCode(_prefs.getString(_currencyKey(userId))),
      monthlyBudgetMinor: _prefs.getInt(_budgetKey(userId)),
      onboardingComplete: _prefs.getBool(_onboardedKey(userId)) ?? false,
      themeMode: theme,
    );
  }

  Future<void> saveThemeMode(ThemeMode mode) => _prefs.setString(_themeKey, mode.name);

  Future<void> saveCurrency(int userId, AppCurrency currency) =>
      _prefs.setString(_currencyKey(userId), currency.code);

  Future<void> saveMonthlyBudget(int userId, int? budgetMinor) => budgetMinor == null
      ? _prefs.remove(_budgetKey(userId))
      : _prefs.setInt(_budgetKey(userId), budgetMinor);

  Future<void> saveOnboardingComplete(int userId) => _prefs.setBool(_onboardedKey(userId), true);
}
