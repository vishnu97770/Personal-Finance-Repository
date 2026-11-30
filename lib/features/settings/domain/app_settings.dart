import 'package:flutter/material.dart' show ThemeMode, immutable;
import 'package:intl/intl.dart';

/// Currencies the app supports. All use two decimal places, which matches
/// how amounts are stored (integer minor units).
enum AppCurrency {
  inr('INR', '₹', 'Indian Rupee', 'en_IN'),
  usd('USD', r'$', 'US Dollar', 'en_US'),
  eur('EUR', '€', 'Euro', 'en_IE'),
  gbp('GBP', '£', 'British Pound', 'en_GB');

  const AppCurrency(this.code, this.symbol, this.displayName, this.locale);

  final String code;
  final String symbol;
  final String displayName;

  /// Locale used for digit grouping, e.g. en_IN gives 1,00,000.00.
  final String locale;

  static AppCurrency fromCode(String? code) =>
      AppCurrency.values.firstWhere((c) => c.code == code, orElse: () => AppCurrency.inr);
}

/// Formats integer minor units for display in the user's currency.
class CurrencyFormatter {
  CurrencyFormatter(this.currency)
    : _full = NumberFormat.currency(
        locale: currency.locale,
        symbol: currency.symbol,
        decimalDigits: 2,
      ),
      _compact = NumberFormat.compactCurrency(
        locale: currency.locale,
        symbol: currency.symbol,
        decimalDigits: 0,
      );

  final AppCurrency currency;
  final NumberFormat _full;
  final NumberFormat _compact;

  /// `125050` → `₹1,250.50`
  String format(int minor) => _full.format(minor / 100);

  /// `125050000` → `₹13L` / `$1M`; used on chart axes where space is tight.
  String compact(int minor) => _compact.format(minor / 100);

  /// Prefixes a sign: `+₹500.00` / `−₹500.00`.
  String signed(int minor) => minor < 0 ? '−${format(-minor)}' : '+${format(minor)}';
}

/// User preferences stored in SharedPreferences.
@immutable
class AppSettings {
  const AppSettings({
    this.currency = AppCurrency.inr,
    this.monthlyBudgetMinor,
    this.onboardingComplete = false,
    this.themeMode = ThemeMode.system,
  });

  final AppCurrency currency;

  /// `null` when the user has not set a budget.
  final int? monthlyBudgetMinor;
  final bool onboardingComplete;
  final ThemeMode themeMode;

  AppSettings copyWith({
    AppCurrency? currency,
    int? Function()? monthlyBudgetMinor,
    bool? onboardingComplete,
    ThemeMode? themeMode,
  }) {
    return AppSettings(
      currency: currency ?? this.currency,
      // A function wrapper lets callers explicitly set the budget to null.
      monthlyBudgetMinor: monthlyBudgetMinor != null
          ? monthlyBudgetMinor()
          : this.monthlyBudgetMinor,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}
