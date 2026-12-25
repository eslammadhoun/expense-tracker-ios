# 2. Requirements

Status: **approved 2026-12-24**

## Purpose

Help one person record what they spend in a few seconds and see where the money goes each month.
The project is also a rehearsal of our workflow before a real app.

## User

One person, on their own iPhone. No account, no sharing.

## Scope

iPhone only, English, iOS 18 or later, data stored on the device.

Built in this order. Each item is a separate feature with its own plan and approval.

1. **Expenses**: add, edit, delete and list
2. **Organise**: categories, search, monthly total
3. **Chart**: spending by category for a month
4. **Currency**: record an expense in another currency, converted using an online rate
5. **App lock**: Face ID, optional, off by default
6. **Audit** and TestFlight build

Not included: accounts, cloud sync, bank connections, budgets, recurring expenses, income, receipts, export, widgets, iPad.

## Main flows

- **Add**: open app → tap + → enter amount → choose category → save. The new expense appears in the list at once.
- **Correct**: tap an expense → edit → save, or swipe to delete.
- **Review**: choose a month → see the total, the chart and the matching expenses.
- **Find**: type in search → the list filters by note and category.

## Business rules

1. An expense has an amount, currency, category and date, and an optional note of up to 200 characters.
2. The amount must be greater than zero, with no more decimal places than its currency allows
   (USD 2, JPY 0, KWD 3), and at most 999,999,999.
3. Money is never stored or calculated as floating point (`Double`), because that causes rounding errors.
4. The date defaults to today. Future dates are not allowed, except that an edited expense may keep
   its saved date, which can be in the future after travelling west.
5. Categories are a fixed list: Food, Transport, Home, Bills, Health, Shopping, Fun, Other. Default: Other.
6. The user picks one main currency on first launch, with ILS preselected. Totals and charts are shown in it.
7. A foreign expense keeps its original amount, the rate used and the converted amount.
   Later rate changes never alter past expenses.
8. An expense belongs to the calendar day chosen when it was recorded, and travelling never changes it.
   Months are Gregorian calendar months.
9. The list shows newest first.
10. Supported currencies: ILS, USD, EUR, GBP, JPY, SAR, AED, KWD, BHD, OMR, QAR, JOD, EGP, IQD, TRY, CAD, AUD, CHF,
    INR, CNY.

## When things go wrong

- **Invalid amount**: Save is disabled and the reason is shown.
- **Reading fails**: say so. Never show it as an empty list.
- **Saving fails**: show an error and keep what the user typed.
- **Accidental delete**: offer Undo.
- **Closing a half-filled form**: ask before discarding.
- **Offline or rate service down**: use the last saved rate and show its date. With no saved rate, let the user
  type one. Main-currency expenses never need the internet.
- **Face ID fails or is unavailable**: fall back to the device passcode.
- **No expenses or no search results**: show a helpful empty state.

## Quality

- Adding an expense takes under 10 seconds.
- The list scrolls smoothly with 5,000 expenses.
- Works with VoiceOver, large text and dark mode.
- Expense data leaves the device only through the user's own iOS backup. Rate requests contain currency codes only,
  never amounts. No analytics.
- With the app lock on, content is hidden in the app switcher.

## Decisions made

1. The main currency cannot change once expenses exist.
2. Categories are a fixed list.
3. English only for now, with text and layout ready for Arabic.
