# 5. Testing

Status: **in use since Feature 1**

## Automated

- **Unit**: money parsing, rounding, currency decimals, month edges, leap days, totals, rate conversion
- **Integration**: store with an in-memory database; rate service with fake network responses
- **UI**: add, edit, delete with undo, and the messages when reading or saving fails
- **Performance**: list and monthly total with 5,000 expenses

## Where tests run

- **While coding**: quick mode, plus only the UI tests being changed, on the newest iOS simulator (iPhone 17, iOS 27.2)
- **Every PR**: all tests on GitHub, on the same simulator
- **PRs that change the app**: also all tests on GitHub on iOS 18.5, the oldest version its machines have
- **Before release**: all tests locally on iOS 18.4. Don't delete that simulator: Apple no longer offers it for download

## By hand, for each feature

- [ ] Real iPhone. Once: run `DatabaseTests` on it from Xcode, because simulators have no file protection
- [ ] Real iPhone, once: the database cannot be read while the phone is locked
- [ ] No internet
- [ ] Bad input, and quick double taps
- [ ] Close the app halfway through an action
- [ ] VoiceOver, largest text size, dark mode

## Known issues to recheck

- Before adding Arabic: with right-to-left layout forced on iOS 27.2, any text field is blank while it is being
  edited, even one with no styling. Users cannot reach this while the app is English only.

## Results

One line per feature: date, iOS versions, what passed, what failed, what was not checked.

- **Feature 1**, 2026-12-25: all automated tests passed on iOS 27.2 and 18.5 on GitHub, and on 18.4 locally. The
  review fixes (#21) came later; their results are in their PR. The user tried the app on their iPhone. Not checked: file protection on a real iPhone, listening with
  VoiceOver, how smooth scrolling feels.
