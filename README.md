# Personal Finance

An offline-first personal finance app built with **Flutter**, **Riverpod** and **SQLite**.
Track income and expenses, stay inside a monthly budget, see where your money goes, and save
toward goals. All data stays on the device.

![CI](https://github.com/vishnu97770/Personal-Finance-Repository/actions/workflows/ci.yml/badge.svg)

---

## Features

| Area | What it does |
|---|---|
| **Accounts** | Local sign-up / sign-in with salted PBKDF2 password hashing, session restore, per-user data isolation |
| **Onboarding** | Three-step first-run setup: welcome → currency (INR, USD, EUR, GBP) → optional monthly budget |
| **Transactions** | Add, edit and delete income/expenses with categories, dates and notes. Swipe to delete with **Undo**, search, income/expense filter, list grouped by day |
| **Dashboard** | This month's net amount and overall balance, budget progress with a "safe to spend per day" figure, spending-by-category donut, goal previews, recent activity |
| **Insights** | Month picker, summary figures, category breakdown, 6-month income vs. expense bar chart |
| **Savings goals** | Create goals with a target and optional deadline, add or withdraw money, progress tracking, "save X per month to hit your date" |
| **Settings** | Currency, monthly budget, light / dark / system theme, delete all transactions (with confirmation) |

Every screen handles **loading, empty and error states**, every form is **validated**, and
failures show a friendly message instead of a crash.

## Tech stack

- **Flutter 3.44 / Dart 3.8**, Material 3 with light and dark themes
- **flutter_riverpod 2.6**: `Notifier` / `AsyncNotifier`, dependency injection through provider overrides
- **sqflite** on mobile and **sqflite_common_ffi** on desktop and in tests: relational data with schema migrations
- **shared_preferences**: lightweight per-user settings
- **intl**: locale-aware currency and date formatting
- **crypto**: PBKDF2-HMAC-SHA256 password hashing
- Charts are drawn with `CustomPainter`, with no chart dependency

## Architecture

The app is organised **feature-first**, with each feature split into three layers:

```
lib/
├── main.dart                 # opens storage, injects it into ProviderScope, startup error screen
├── app.dart                  # MaterialApp + AuthGate (state-driven root screen)
├── core/
│   ├── database/             # AppDatabase: schema, versioned migrations
│   ├── errors/               # AppException + user-friendly error mapping
│   ├── theme/                # design tokens (spacing, colours), light/dark themes
│   ├── utils/                # money parsing/formatting, dates, validators
│   ├── widgets/              # shared empty/error/loading views, snackbars, dialogs
│   └── providers.dart        # infrastructure providers (db, prefs, clock)
└── features/
    ├── auth/                 # sign-up/in, session, password hashing
    │   ├── domain/           #   AppUser, AuthRepository (interface), PasswordHasher
    │   ├── data/             #   SqliteAuthRepository, SessionStore
    │   └── presentation/     #   AuthScreen, AuthController
    ├── transactions/         # same three layers
    ├── insights/             # dashboard, analytics, pure-Dart FinanceCalculator
    ├── goals/
    ├── settings/
    ├── onboarding/
    ├── profile/
    └── home/                 # bottom-navigation shell
```

- **Domain** holds plain Dart models, repository *interfaces* and business rules, with no Flutter or
  SQLite imports. For example, `FinanceCalculator` computes monthly summaries, budget status
  and trends, and is fully unit-tested.
- **Data** holds the SQLite / SharedPreferences implementations. It is the only layer that knows
  table and column names.
- **Presentation** holds widgets and Riverpod controllers. Widgets depend on controllers, controllers
  depend on repository interfaces, and providers wire in the concrete implementation.

### Key engineering decisions

| Decision | Why |
|---|---|
| **Money stored as integer minor units** (paise/cents) | Floating-point amounts accumulate rounding errors (`0.1 + 0.2 != 0.3`). Integers are exact. |
| **Versioned SQLite migrations** (v1 → v4) | Existing users keep their data. v4 merges the old `expenses` and `income` tables into one `transactions` table, converts REAL amounts to integers and assigns an owner. Covered by a migration test. |
| **Every query is scoped by `user_id`** | One account can never read or modify another's data. Enforced in the repository and tested. |
| **Salted PBKDF2 instead of plain-text passwords** | Older versions stored plain text. Legacy passwords are upgraded transparently on the next sign-in. |
| **State-driven navigation (`AuthGate`)** | The root screen is derived from auth and onboarding state, so signing in or out cannot leave a stale back stack. |
| **Optimistic delete with rollback** | Swipe-to-dismiss needs the item gone immediately. If the database write fails, the list is restored and an error is shown. |
| **Injectable clock and storage** | `clockProvider`, `appDatabaseProvider` and `sharedPreferencesProvider` are overridden in tests, which makes "this month" logic and persistence deterministic. |
| **Granular rebuilds with `select`** | Widgets watch only the slice of state they render, for example the theme mode rather than all settings. |
| **Category enum persisted by name** | Type-safe, consistent icons and colours. Labels can change without a migration, and unknown values fall back safely. |

## Testing

```bash
flutter test
```

51 tests in three groups:

- **Unit:** money parsing and formatting, validators, finance calculations (summaries, budget,
  trends), goal maths, search and grouping, password hashing against a published PBKDF2 reference vector.
- **Data:** repositories against a real in-memory SQLite database (CRUD, ordering,
  per-user isolation, DB constraints, legacy-password upgrade), plus a **v3 → v4 migration test**
  that builds an old-format database and checks every row is converted correctly.
- **Widget / end-to-end:** sign up → onboarding → add an expense → dashboard updates → *restart
  the app* → still signed in with the data intact; wrong-password error handling.

The [CI workflow](.github/workflows/ci.yml) runs `dart format`, `flutter analyze` with strict
lints, and the full test suite on every push and pull request, then builds a debug APK.

## Getting started

```bash
git clone https://github.com/vishnu97770/Personal-Finance-Repository.git
cd Personal-Finance-Repository
flutter pub get
flutter run            # Android emulator/device, or -d linux for desktop
```

Requires Flutter 3.35+ (developed on 3.44.4). On Linux desktop, install `libsqlite3-dev`.

## Known limitations and next steps

These are deliberate scope choices for an offline, single-device app:

- **Authentication is local only.** It protects separate profiles on a shared device. A production app
  would use a backend or a service like Firebase Auth, with secure token storage.
- **No cloud sync or backup.** A next step would be CSV export/import, then sync behind the existing
  repository interfaces. Only the data layer would change.
- **No recurring transactions** or multi-currency conversion yet.

## Documentation

- [Demo script](docs/DEMO_SCRIPT.md): a 5-minute walkthrough for reviewers
- [Interview notes](docs/INTERVIEW_NOTES.md): design rationale and likely technical questions

## License

See [LICENSE](LICENSE).
