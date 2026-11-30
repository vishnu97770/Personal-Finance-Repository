# Interview notes

Questions a reviewer is likely to ask about this project, with answers grounded in the code.

## Architecture and state management

**Why Riverpod rather than Provider, BLoC or setState?**
Riverpod is compile-safe, needs no `BuildContext` to read state, and makes dependency injection
trivial: `main.dart` and the tests override `appDatabaseProvider` and `sharedPreferencesProvider`.
`AsyncNotifier` gives loading, data and error states for free, and the UI renders them with `.when`.
BLoC would also work but needs more boilerplate for an app this size.

**How do you avoid unnecessary rebuilds?**
Widgets watch narrow slices with `ref.watch(provider.select(...))`. For example, `FinanceApp` only
rebuilds when `themeMode` changes. Derived data (monthly summary, budget status) lives in separate
providers, so it recomputes only when transactions change. Lists use `ListView.builder` and widgets
use `const` constructors, which the analyzer enforces.

**Why a repository layer?**
Controllers depend on an interface such as `TransactionRepository`, not on SQLite. That keeps SQL in one
file, lets tests use an in-memory database, and means cloud sync could be added by changing only the
data layer.

**Walk me through adding a transaction.**
Form validation → `TransactionsController.add` → `SqliteTransactionRepository.insert` (scoped
by `user_id`) → the controller updates its state with the saved row → derived providers (summary,
budget, charts) recompute → the dashboard rebuilds. The state is updated only after the database write
succeeds, so the UI never shows unsaved data.

**Why is delete different (optimistic)?**
`Dismissible` requires the item to leave the tree immediately. So the controller removes it from
state first, writes to the database, and restores the previous list if the write throws. Undo
re-inserts the row with its original id.

## Data and persistence

**Why store money as integers?**
Doubles can't represent most decimal fractions exactly, so sums drift. Amounts are stored as
minor units (paise/cents) and only formatted for display with `intl`.

**How do you handle schema changes for existing users?**
`AppDatabase.schemaVersion` plus an `onUpgrade` migration. v4 creates the new tables inside a
transaction, copies the old `expenses` and `income` rows (converting REAL to integer and mapping old
category names), then drops the old tables. A test builds a real v3 database file and verifies
the result.

**SQLite vs SharedPreferences: what goes where?**
Relational, queryable, growing data (users, transactions, goals) goes in SQLite. Small key-value
settings (theme, currency, budget, onboarding flag, session) go in SharedPreferences.

## Security

**How are passwords stored?**
With salted PBKDF2-HMAC-SHA256 (10,000 iterations, a 16-byte random salt), compared in constant
time. Old plain-text passwords are re-hashed the first time that user signs in. This is local
profile protection. A production app would authenticate against a backend and keep tokens
in secure storage.

## Testing and quality

**What did you test, and why those things?**
- The highest-risk logic: money maths, budget and goal calculations, password hashing (checked against
  a published reference vector).
- Data integrity: per-user isolation, constraints, and the migration.
- One end-to-end widget test of the main journey, including an app restart to prove persistence.
  It caught a real layout overflow on the sign-in screen.

**How do you test code that depends on "now"?**
`clockProvider` injects the current time, so month-boundary logic is deterministic in tests.

**How is quality enforced?**
`analysis_options.yaml` uses `flutter_lints` plus strict casts and extra rules. CI runs
`dart format`, `flutter analyze` and `flutter test`, then builds an APK, on every push.

## What would you do next?

1. CSV export/import (backup), then cloud sync behind the repository interfaces.
2. Recurring transactions and budget-per-category alerts with local notifications.
3. Localization (`intl` ARB files) and a full accessibility pass (semantics labels, large fonts).
4. Golden tests for the charts.
