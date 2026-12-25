---
paths:
  - "**/*.swift"
---
# Swift style

- Prefer `struct` and `enum`. Use `class` for identity or shared mutable state, and mark it `final`.
- Model mutually exclusive states as an enum (`idle / loading / loaded / failed`), not several booleans.
- Use `async/await` and structured concurrency. UI state is `@MainActor`; shared mutable state belongs in an `actor`.
- Actor state can change across every `await`: recheck assumptions after it.
- Handle cancellation. Prefer `.task` over `Task {}` in `onAppear`. Don't show `CancellationError` to the user.
- While iOS 18 is supported, give each of our main actor classes `nonisolated deinit {}` and add it to `DeinitTests`.
  A Swift bug can crash iOS 18 when the automatic one runs outside a task.
- `@unchecked Sendable` and `nonisolated(unsafe)` need a comment explaining why they are safe.
- No force unwrap, `try!` or `as!`. If one is truly safe, put the reason in a comment beside
  `// swift-format-ignore: <RuleName>`.
- Don't swallow errors: no `try?` or empty `catch` unless ignoring the failure is intended and commented.
- Check escaping closures and long-lived tasks for retain cycles; use `[weak self]` where one exists, not by reflex.
- User-facing text is localizable. Layouts use leading/trailing so they work right-to-left.
- Comments explain why, not what.
