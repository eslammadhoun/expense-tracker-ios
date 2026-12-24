---
paths:
  - "**/*Tests/**/*.swift"
  - "**/*Tests.swift"
---
# Testing

- Follow the test pyramid: many unit tests, fewer integration tests, few UI tests.
- Unit and integration tests use Swift Testing (`@Test`, `#expect`, `#require`).
- UI tests use XCTest with XCUIAutomation. Performance tests use XCTest `measure`; Swift Testing has no equivalent.
- Test behaviour, not implementation details. Cover failures and edge cases as well as the happy path.
- Tests must be deterministic: no real network, no `sleep`, no dependence on order. Inject clocks, dates and IDs.
- Prefer small hand-written fakes. Test networking through a custom `URLProtocol`.
- A bug fix starts with a test that fails without the fix.
- Never weaken, skip or delete a test to make the gate pass. Report the failure.
