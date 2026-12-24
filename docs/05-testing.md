# 5. Testing

Status: **plan is a draft; nothing tested yet**

## Automated

- **Unit**: money parsing, rounding, currency decimals, month edges, leap days, totals, rate conversion
- **Integration**: store with an in-memory database; rate service with fake network responses
- **UI**: add, edit, and delete with undo
- **Performance**: list and monthly total with 5,000 expenses

## Where tests run

- **Every stage**: newest iOS simulator (iPhone 17, iOS 27.2)
- **End of each feature, and before release**: also the oldest supported version (iPhone 13, iOS 18.4)

## By hand, for each feature

- [ ] Real iPhone
- [ ] No internet
- [ ] Bad input, and quick double taps
- [ ] Close the app halfway through an action
- [ ] VoiceOver, largest text size, dark mode

## Results

One line per feature: date, iOS versions, what passed, what failed, what was not checked.
