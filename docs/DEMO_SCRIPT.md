# Demo script (about 5 minutes)

A walkthrough that shows the product and the engineering behind it. Start from a fresh install
on an Android emulator or a phone.

## 1. First run (1 min)

1. Open the app. The **sign-in** screen appears.
   - Tap **Sign in** with empty fields to show inline validation.
   - Enter a wrong email/password to show the friendly error: *"Invalid email or password."*
2. Tap **New here? Create an account**, then enter a name, email and password, and create the account.
3. **Onboarding:** pick a currency, then set a monthly budget (e.g. 20,000).
   > Talking point: onboarding is stored per user, and the root screen is chosen from state
   > (`AuthGate`), not by pushing routes.

## 2. Core flow (2 min)

1. On the **Dashboard**, point out the empty states. They explain what to do next.
2. Tap **Add**:
   - Add an **income**: Salary, 50,000.
   - Add a few **expenses**: Food 250 "Lunch", Transport 120, Groceries 1,800.
   - Show validation: an amount of `0`, letters, or no category selected.
3. Back on the Dashboard: the net amount, budget progress, the *safe to spend per day* figure, and the
   category donut all update immediately.
4. **Activity tab:** search "lunch", filter Expense only, and look at the list grouped by day.
   - **Swipe to delete**, then tap **Undo**. The item returns with the same id.
   - Tap an item to **edit** it.

## 3. Insights and goals (1 min)

1. **Insights:** change the month, then go through the summary figures, the category breakdown and the 6-month trend chart.
   > Talking point: the charts are hand-drawn with `CustomPainter`. The numbers come from a pure
   > Dart `FinanceCalculator` that is unit-tested.
2. **Goals:** create "New Laptop", 60,000, with a deadline 6 months out. Point out the required
   monthly saving, then **add money** and watch the progress bar.

## 4. Reliability and polish (1 min)

1. **Profile → Settings:** switch to **dark theme** and change the currency. Every amount re-formats.
2. **Kill the app and reopen it.** You are still signed in and all data is there (SQLite +
   session restore).
3. Sign out and create a **second account**. It sees none of the first account's data.

## 5. Code tour (if asked)

- `lib/features/transactions/`: the domain, data and presentation layers side by side
- `lib/core/database/app_database.dart`: schema + v4 migration
- `test/widget/app_flow_test.dart`: the end-to-end test that covers this demo
- `.github/workflows/ci.yml`: format, analyze, test and build on every push
