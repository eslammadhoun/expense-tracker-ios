# 3. Design

Status: **approved 2026-12-24**. Implements `docs/02-requirements.md`.

## Shape of the app

```
SwiftUI views ──reads (@Query)──▶ SwiftData (on device)
      │                               ▲
      └──actions──▶ ExpenseStore ──writes
                        │
                        └── plain Swift rules: Money, LocalDay, MonthSummary
Later: views ──▶ RateService ──▶ exchange-rate API
```

- **Views** show data and pass on taps.
- **ExpenseStore** is the only place that adds, edits or deletes expenses. It validates, saves and reports errors.
- **Rules** are plain Swift types that know nothing about screens or storage, so they are quick to test.

No full Clean Architecture: with one data source and simple rules, separate Domain and Data layers would mostly copy
values between similar types.

## Folders

```
ExpenseTracker/
├── App/            app entry, database setup
├── Shared/         Money, Currency, LocalDay, Expense, ExpenseStore
└── Features/
    ├── Expenses/   list, add/edit form, search, monthly total
    ├── Chart/
    ├── Currency/   rate service, currency picker
    └── AppLock/
ExpenseTrackerTests/      Swift Testing
ExpenseTrackerUITests/    XCTest: UI and performance
```

Folders are created when a feature needs them, not in advance.

## Data

**Expense** (SwiftData `@Model`, a class because SwiftData requires it)

- `id`, `createdAt`, `note`
- `day`: calendar day, stored as a number such as `20261224` so the database can sort and filter it
- `category`: stored as text, exposed as an enum
- `amountMinor`, `currencyCode`: what the user paid
- `mainAmountMinor`: the amount in the main currency, used for all totals
- `rate`, `rateDate`: added with the currency feature, empty for main-currency expenses

**AppSettings** (SwiftData, one record): main currency. It lives with the expenses because every total depends on it.
**Preferences** (UserDefaults, not sensitive): app lock on or off.
**Last rates** (JSON file in Application Support): kept for offline use.

There are no secrets in this app, so Keychain is not used.

## Key decisions

1. **SwiftData, not SQLite.** It is Apple's own, works directly with SwiftUI and is enough for 5,000 expenses.
   Cost: less control over queries. If the speed target is missed, we revisit this.
2. **Money is a whole number of the smallest unit**: $12.50 is stored as `1250`. Adding is exact.
   `Decimal` is used only while converting currencies, then rounded once, half up.
3. **Our own table of supported currencies and their decimals.** Stored amounts depend on it, so it must not change
   with iOS. Apple's formatter gives the Iraqi dinar 0 decimals, for example, while the ISO standard says 3.
4. **An expense stores a calendar day, not a moment in time.** Otherwise one added late on 31 January could move to
   February when the user travels. The time zone matters only when choosing "today".
5. **Protocols only at two boundaries**: the rate service and Face ID, because tests must not use the real ones.
   `ExpenseStore` needs none; tests give it an in-memory database, and can replace the date and the save step.
6. **Exchange rates from Frankfurter** (`api.frankfurter.dev/v2`): free, no key, and dated rates.
   Checked on 2026-12-24 for all supported currencies. It offers no guarantee of staying up, so
   saved and typed rates are the fallback.
7. **No third-party packages.** Swift Charts, LocalAuthentication and URLSession cover everything.

## Concurrency

Everything runs on the main actor except network calls, which `await` without blocking the screen.
With small reads and writes this is simple and avoids race conditions. Swift 6 language mode is on, so the compiler
reports data races as errors.

## Errors

- `ExpenseStore` throws a typed error; the screen shows a message and keeps the user's input.
- Autosave is off. Each action saves explicitly, and a failed save is rolled back.
  For edits we also restore the old values ourselves, because iOS 18 keeps the edited ones in memory.
- If the database cannot be opened or read, show an error screen. Never delete the data and start again.
- If the files cannot be protected, the app does not open them: privacy comes before access here.
- The database schema is versioned from the first release, so updates can migrate existing data.

## Privacy

- The database files use iOS file protection (encrypted while the phone is locked). It is set on each file after
  opening, because SwiftData may choose a weaker one than the folder has.
- Rate requests contain currency codes only. Logs name the kind of error; its details, which could contain expenses,
  are hidden.
- The app lock hides content; it does not add encryption.

## Project settings

- iPhone only, iOS 18.0 minimum, Swift 6 language mode, main actor by default
- One app target, two test targets, one shared scheme named `ExpenseTracker`
- GitHub Actions runs the quality gate on every PR, with the same Xcode version as the Mac (27.2)
- Anything newer than iOS 18 needs an `#available` check and a fallback, so we avoid it unless it is clearly worth it
- Bundle ID: `com.example.ExpenseTracker` (placeholder, replace before TestFlight)
